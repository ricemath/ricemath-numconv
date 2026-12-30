//! Checks that each workflow installs the programs it calls and defines the names it uses.
//! The crate package has no `.github/` folder: then the tests print a message and pass.

use std::fs;
use std::path::PathBuf;

#[cfg(test)]
fn workflows() -> Option<Vec<(String, String)>> {
    let dir = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join(".github/workflows");
    if !dir.is_dir() {
        println!("workflow_programs: .github/workflows not found here, test skipped");
        return None;
    }
    let mut found = Vec::new();
    for entry in fs::read_dir(&dir).unwrap() {
        let path = entry.unwrap().path();
        if path.extension().is_some_and(|e| e == "yml") {
            let name = path.file_name().unwrap().to_string_lossy().into_owned();
            found.push((name, fs::read_to_string(&path).unwrap()));
        }
    }
    found.sort();
    Some(found)
}

/// Splits a workflow text into its jobs (name, body).
#[cfg(test)]
fn jobs(text: &str) -> Vec<(String, String)> {
    let Some((_, rest)) = text.split_once("\njobs:\n") else {
        return Vec::new();
    };
    let mut out: Vec<(String, String)> = Vec::new();
    for line in rest.lines() {
        let is_head = line.starts_with("  ")
            && !line.starts_with("   ")
            && line.trim_end().ends_with(':')
            && !line.trim().starts_with('#');
        if is_head {
            out.push((line.trim().trim_end_matches(':').to_string(), String::new()));
        } else if let Some(last) = out.last_mut() {
            last.1.push_str(line);
            last.1.push('\n');
        }
    }
    out
}

/// The text of a job before the first line that matches `needle` as a command word.
#[cfg(test)]
fn uses_word(body: &str, word: &str) -> Option<usize> {
    let mut offset = 0;
    for line in body.lines() {
        let t = line.trim_start().trim_start_matches("- ").trim_start();
        let t = t.strip_prefix("run: ").unwrap_or(t);
        if !t.starts_with('#')
            && (t.starts_with(&format!("{word} ")) || t.contains(&format!("&& {word} ")))
        {
            return Some(offset);
        }
        offset += line.len() + 1;
    }
    None
}

#[test]
fn each_lib_name_that_is_used_is_defined() {
    let Some(files) = workflows() else { return };
    for (file, text) in files {
        let mut rest = text.as_str();
        let mut used = Vec::new();
        while let Some(i) = rest.find("LIB_") {
            let tail = &rest[i..];
            let len = tail
                .find(|c: char| !(c.is_ascii_uppercase() || c.is_ascii_digit() || c == '_'))
                .unwrap_or(tail.len());
            used.push(tail[..len].to_string());
            rest = &tail[len..];
        }
        for name in used {
            let defined = text
                .lines()
                .any(|l| l.trim_start().starts_with(&format!("{name}:")));
            assert!(defined, "{file}: {name} is used but not defined");
        }
    }
}

#[test]
fn cpanm_and_pytest_are_installed_before_use() {
    let Some(files) = workflows() else { return };
    for (file, text) in files {
        for (job, body) in jobs(&text) {
            if let Some(at) = uses_word(&body, "cpanm") {
                let before = &body[..at];
                let line = body[at..].lines().next().unwrap_or("");
                // The call that is the install step itself comes after "Install cpanm".
                let step = before.rfind("Install cpanm");
                assert!(
                    step.is_some() || line.contains("apt-get install"),
                    "{file}: job {job} calls cpanm with no earlier Install cpanm step"
                );
                let step = &body[step.unwrap_or(0)..at];
                assert!(
                    step.contains("cpanminus")
                        && step.contains("PERL5LIB=$HOME/perl5/lib/perl5")
                        && step.contains("\"$GITHUB_ENV\""),
                    "{file}: job {job} does not set PERL5LIB in GITHUB_ENV"
                );
            }
            if let Some(at) = uses_word(&body, "pytest") {
                assert!(
                    body[..at].contains("pip install") && body[..at].contains("pytest"),
                    "{file}: job {job} calls pytest with no earlier install"
                );
            }
        }
    }
}

#[test]
fn java_jobs_have_the_setup_java_step() {
    let Some(files) = workflows() else { return };
    for (file, text) in files {
        assert!(
            !text.contains("JAVA_HOME_"),
            "{file}: names a JAVA_HOME_ variable"
        );
        for (job, body) in jobs(&text) {
            let calls = ["javac", "java", "mvn"]
                .iter()
                .filter_map(|w| uses_word(&body, w))
                .chain(body.find("java/tools/replay.py"))
                .chain(body.find("java/pom.xml"))
                .min();
            if let Some(at) = calls {
                let setup = body.find("actions/setup-java@");
                assert!(
                    setup.is_some_and(|s| s < at),
                    "{file}: job {job} uses Java with no earlier setup-java step"
                );
            }
        }
    }
}
