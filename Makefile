.PHONY: init tiers up doctor validate test
init: ; python3 cli/labctl.py init
tiers: ; python3 cli/labctl.py tiers
up: ; python3 cli/labctl.py up --env local --attack-tier basic --detect-tier basic
doctor: ; python3 cli/labctl.py doctor
validate: ; bash scripts/validate.sh
test: ; python3 -m pytest tests/ -q
