# Maintenance report

- **Trigger:** incident
- **Found:** 13 Mar 2027, by Sam Okafor (owner, Example Bakery), on the live order site
- **Still happening:** no: the email provider's key was renewed at 10:40
- **Decision:** fix now, by Sam Okafor

## What happened

No ready emails were sent between opening at 07:00 and 10:40 on Saturday 13 Mar 2027. Nineteen orders were marked ready in that time and eleven of those customers had ticked the box. Staff took about fifteen "is it ready?" calls.

- Reported by Sam Okafor by message, 13 Mar 2027.
- Seen in this session: the hosting platform's log shows the email provider refusing every send in that window because the shop's sending key had expired.

## What should have happened

Each of the eleven customers gets one ready email within a minute of the order being marked ready, and somebody is told the same morning if sending stops.

## Approved requirement

None: the contract on #12 says an email is sent, and says nothing about what happens when sending fails or who is told.

## Why nothing caught it

It differs only in production. The tests use a stand-in for the email provider, so an expired key on the live site is invisible to them.

## The test that would have caught it

- **Given** the live order site and its real sending key
- **When** the shop's daily check asks the email provider whether the key can still send
- **Then** the check fails and messages the owner if the key is refused or expires within 14 days
- **Runs:** scheduled check against the live site, every morning before opening, in the repository's scheduled workflow

## Open questions

- Should a failed send be retried, and for how long? Sam Okafor decides.
