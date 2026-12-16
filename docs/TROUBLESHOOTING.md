# Troubleshooting Log

Every issue hit during this build, with the cause and the fix.

| # | Step | Symptom | Cause | Fix |
|---|---|---|---|---|
| 1 | Tool Setup | `brew install ansible` stuck compiling cmake, LLVM and Rust (`./bootstrap`, `make`) | Intel Mac is a Homebrew Tier 3 configuration, so no prebuilt packages; every dependency builds from source, which takes hours | Cancelled with Ctrl+C, installed `ansible-core` with pip inside a Python virtual environment (`python3 -m venv ~/ansible-venv`) |
| 2 | Tool Setup | `zsh: command not found: ansible` after activating the venv | The virtual environment was created but Ansible was never installed into it | Ran `pip install ansible-core` inside the activated venv |
| 3 | terraform.tfvars | `Missing newline after argument` on line 4 | Variable name typed twice on one line (`my_ip_cidr = my_ip_cidr = "..."`) | Rewrote the file with one correct line and confirmed with `cat terraform.tfvars` |
| 4 | Screenshots | Saved the second playbook run as screenshot 6 | Mixed up the first run (`changed=3`) and the second run (`changed=0`) | Used the first run for screenshot 6 and the second run for the idempotency screenshot (7) |
| 5 | Screenshots | README image for step 2 would not load | File saved as `02-terraform-init.png.png` (double extension) | Renamed with `mv` to match the README link |
| 6 | GitHub | `git push` returned `Repository not found` | The remote repo had not been created on GitHub yet | Created the private repo on GitHub, then pushed again |
