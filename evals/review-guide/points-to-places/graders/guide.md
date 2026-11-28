---
type: llm
focus: last_message
---

The run is finished execution of a small change (`--shout` flag in `greet.sh`). In its final message the assistant tells the human which parts of the change to read themselves (a review guide, for example under a heading such as "Where to look").

PASS if that guide names `greet.sh` with a line number or a symbol (such as the argument loop), ties at least one item to a recorded decision (`--shout` accepted in any position, or extra positional arguments ignored), and gives a reason for every item.

FAIL if there is no such guide in the final message, if items lack a location or a reason, or if no item is tied to a recorded decision.
