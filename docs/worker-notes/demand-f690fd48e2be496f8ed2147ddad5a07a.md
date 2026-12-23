Checked the Ada gate steps (tools/gate.sh lines 228-248). The Ada library builds clean with warnings as errors.
The gate stops at the R9 tool check: AUnit (gprls -P aunit) is not installed on this host. gnatcheck is also not on PATH here.
The gate fails by design when a tool is missing (standing rule R9). No code change is needed; the host needs AUnit and gnatcheck.
