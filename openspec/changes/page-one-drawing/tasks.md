# Tasks

Tests come first. No task connects a real device before 6.3.

## 1. Rules

- [ ] 1.1 Words, strip and options text for each state; verify with unit tests for every state and trouble, and that VoiceOver names the device in each one
- [ ] 1.2 What a press does, who the strip speaks about, the pages of the map, the 400 ms; verify with unit tests for each scenario
- [ ] 1.3 Places, cables, plugs, waves and numbers; verify with unit tests against the tables of `5-build.md`

## 2. Drawing

- [ ] 2.1 Lines that do not scale, bases on the pixel grid, the pictograms; verify that drawings outside page 1 do not change
- [ ] 2.2 The map with frames under the cables, this mac as a button, chevrons; verify with renders of every state beside the manual
- [ ] 2.3 The receiver's drawing; verify the same way

## 3. The page

- [ ] 3.1 `ODSheet` with a page that is one drawing, `ODDeck`, `ODStrip`, `ODOptions`; verify folding, Escape and Reduce Motion
- [ ] 3.2 Transmitter: options of this mac and of a device, three pages; verify with UI tests
- [ ] 3.3 Receiver: options of both macs, two pages; verify with UI tests

## 4. The other pages

- [ ] 4.1 "other devices", the app page and the titles of warnings; verify with UI tests

## 5. Clean-up

- [ ] 5.1 Remove the pages and drawings nothing uses any more, update the samples and the catalogue; verify that every sample opens

## 6. Check

- [ ] 6.1 Unit tests, and builds of the sender, the Mac receiver and OpenDisplay One
- [ ] 6.2 UI tests of OpenDisplay One
- [ ] 6.3 By hand, with a real device: the list in `5-build.md` 5.7
