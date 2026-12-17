# Security

Report vulnerabilities privately through GitHub's "Report a vulnerability" on
https://github.com/george-garzon/aero/security, not in public issues.

In scope: the `aero` CLI (it writes files into your project), the registry format, and
the docs site's preview messaging. The CLI only reads local registries, writes only
inside the detected project root, refuses path traversal and symlink escapes, and never
runs code it reads.
