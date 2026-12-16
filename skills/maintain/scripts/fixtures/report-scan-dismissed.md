# Maintenance report

- **Trigger:** scan
- **Found:** 15 Mar 2027, by the weekly dependency scan, on the default branch
- **Still happening:** yes
- **Decision:** dismiss, by Alex Kim (builder)

## What happened

The weekly dependency scan reported a known weakness in the image-resizing library, rated medium.

- Seen in this session: the scan's report for 15 Mar 2027, and the lock file, which lists the library only among the tools used to build the site.

## What should have happened

No library with a known weakness runs on the live order site.

## Approved requirement

None: no approved contract covers which libraries the build may use.

## Why nothing caught it

No test covers it. The weakness was published after the last release.

## Why it is dismissed

The library runs only while the site is being built, on the build machine, and never on the live site. The weakness needs an attacker to supply an image, and the build resizes only the shop's own photos. Look again if the site ever accepts photos from customers.

## Open questions

None.
