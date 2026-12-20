Each task says who does it: (you) in Xcode, the Simulator or on the phone, (agent) the coding agent from the command line.

## 1. Word data

- [ ] 1.1 (agent) Add examples, forms, synonyms and origin to `Word` and the sample words; verify with tests that every word has a definition and examples, each italic substring occurs in its sentence, and adverbs have no forms

## 2. Card and panel

- [ ] 2.1 (agent) Add the panel with its three tabs; verify the build succeeds
- [ ] 2.2 (agent) Remove the definition from the card, add the hint, open the panel on tap and swipe up, and add the debug arguments; verify the build and unit tests pass
- [ ] 2.3 (you) In the Simulator, check that tap and swipe up open the panel, swipe down and the close button close it, and left and right still change words; if swipe up misbehaves, the agent revises the design

## 3. Verify

- [ ] 3.1 (agent) Screenshot the card and each tab, including a verb's forms, normally and at the largest text size; check the spec scenarios, then restore the text size
- [ ] 3.2 (you) Run on the iPhone; check the panel and read through the new sample content
- [ ] 3.3 (agent) Apply the adjustments from 3.2 and verify the unit tests pass
- [ ] 3.4 (you) Confirm the adjustments on the iPhone

## 4. Ship

- [ ] 4.1 (agent) Update the `word-card` spec's Purpose, which says the card shows the meaning; verify `openspec validate --specs` and `openspec validate word-detail --strict` pass
- [ ] 4.2 (agent) Open a pull request that says `Refs #22` and links this change; verify Copilot's review is requested
