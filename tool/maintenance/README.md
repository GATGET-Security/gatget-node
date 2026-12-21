# Trying the maintenance scripts

The app sends the shell scripts of `lib/core/maintenance/scripts.dart` to
managed systems. `print_script.dart` prints them, so they can be tried in a
**disposable** container. Never point this at a system you care about.

```bash
docker run -d --name gn-test ubuntu:24.04 sleep infinity
gn() { dart run tool/maintenance/print_script.dart "$@" | docker exec -i gn-test /bin/sh -s; }

gn check-refresh            # package lists, plan, digest, identity
gn start 0123456789abcdef <ident> <digest>
gn status 0123456789abcdef  # repeat until "result=" appears
gn readiness                # facts for a release upgrade
gn identity
```

Worth repeating after changes to the scripts:

- a plan that changed after the check (`plan-changed`, nothing installed),
- a second start with the same id (`duplicate`) and another id (`active`),
- another package manager holding the lock (`busy`),
- `docker restart gn-test` while a job runs (reported as interrupted),
- half a script piped to `sh` (syntax error, nothing runs).
