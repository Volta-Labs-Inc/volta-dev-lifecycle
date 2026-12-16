# Maintenance report

- **Trigger:** [[one word: incident, bug or scan]]
- **Found:** [[the date, who or what found it, and on which environment]]
- **Still happening:** [[yes, no: what stopped it, or not known: why]]
- **Decision:** [[fix now, schedule or dismiss]], by [[the person who decided, and their role; if nobody has yet, replace "by" and the name with "recommended: not yet decided"]]

## What happened

[[What a person saw, when, who it affected and for how long, in plain words.]]

- [[Each piece of evidence on its own line, starting "Seen in this session:" or "Reported by <who>, <when>:".]]

## What should have happened

[[The behaviour that was expected, in the words of the approved requirement where there is one.]]

## Approved requirement

[[The issue and identifier it breaks, with the requirement's words, such as: #12 SR-02: "...". Or "None:" and why: no approved contract covers it, or the cause is outside the system.]]

## Why nothing caught it

[[Usually one of: no test covers it; a test covers it at the wrong level; a test checks the wrong thing; it differs only in production; no test can see it. Then one sentence saying how.]]

## The test that would have caught it

- **Given** [[the starting situation]]
- **When** [[what is done]]
- **Then** [[what must be true]]
- **Runs:** [[the level of test, and the regular test run or scheduled check it joins]]

## Why it is dismissed

[[Only for a dismissal, in place of the section above: why nothing will change, and what would make it worth looking at again.]]

## Open questions

[[Each question and who can answer it, or "None."]]
