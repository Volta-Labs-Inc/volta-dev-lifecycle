# Maintenance report

- **Trigger:** bug
- **Found:** 6 Mar 2027, by a customer who phoned the shop, on the live order site
- **Still happening:** yes
- **Decision:** fix now, by Sam Okafor (owner, Example Bakery)

## What happened

A customer who ticked "Email me when it's ready" received two ready emails for order 1048, four minutes apart. Staff had pressed "Mark ready" twice because the first press showed no change on a slow connection.

- Reported by the customer by phone, 6 Mar 2027, and passed on by Sam Okafor.
- Seen in this session: pressing "Mark ready" twice on a test order in the local copy sends two emails.

## What should have happened

One email for the order, however many times staff press the button.

## Approved requirement

#12 SR-02: "When staff mark an order ready and the customer ticked the box, the product must send one email naming the order number."

## Why nothing caught it

A test covers it at the wrong level. The existing test checks that one press sends one email. No test presses the button twice.

## The test that would have caught it

- **Given** an order placed with the box ticked
- **When** staff mark it ready twice
- **Then** exactly one ready email is sent for that order
- **Runs:** integration test, in the test run every pull request already runs (`npm test`)

## Open questions

None.
