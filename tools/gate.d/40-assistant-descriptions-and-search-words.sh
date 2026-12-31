step "Assistant descriptions: an entry, a true example and a found question for each function"
rm -rf target/assistant-wheel
mkdir -p target/assistant-wheel
python3 -I -c 'import glob, sys, zipfile; zipfile.ZipFile(glob.glob("target/python-wheel/*.whl")[0]).extractall(sys.argv[1])' target/assistant-wheel
PYTHONPATH=target/assistant-wheel python3 tools/check_assistant.py pyrmathnumconv --self-test
PYTHONPATH=target/assistant-wheel python3 tools/check_assistant.py pyrmathnumconv
