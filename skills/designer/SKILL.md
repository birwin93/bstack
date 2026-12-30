---
name: designer
description: Rules for app screens in any project. Say each thing once, cut text that does no work, use a few text roles with clear contrast, let spacing group things, use icons for inline actions, simplify before you add a place, and build from one set of components that checks keep. Also covers how to run a design pass. Use it when you design, mock, build, restyle or review UI.
---

# Designer

A screen works when a reader looks at it once and knows three things: what it is, what needs them, and what to press. Most fixes remove something.

Before you design, write one sentence that says what the person came to understand or do. Then build the simplest complete way to get there.

## Say each thing once

- Put each fact in one place. A count goes in the header or the subtitle, not both. An item shows as a card or as a chip, not both.
- Give each action one control per screen. If Stop is in the input, it does not also go in the header.
- Set each thing up in one place. A create flow asks for the minimum. The rest lives on the settings page that already exists.
- Call each thing by one name across screens, code and copy. A model, a state or a feature has the same words everywhere.
- Before you add a label, check whether the title, the icon or the position already says it.

## Cut text that does no work

- Don't put an explanation paragraph under every heading. If a setting needs a sentence, put a short one in the row's description.
- Don't label a value the screen already shows. Write no "Status: Done" beside a done glyph, and no "On" beside a switch.
- Hide empty sections in a list. Don't print "No X yet" for each one. An empty page gets one line that says what goes there. Mention the add control only if it is on screen.
- Give an error or a down state one plain sentence and a Retry button. Put codes and reasons in a tooltip or a log.
- Keep code words out of the UI. That means ids, internal names and the names of retired features.
- Keep placeholders short. A placeholder must never look like a typed value.
- A tooltip names its action. It does not list a menu.

## Text: a few roles with clear contrast

- Content uses four roles: page title, section title, row title and description. Chrome titles, control text, reading text and code have their own small set. Nothing else exists.
- Name each role by its job, not its size, so that one edit changes it everywhere.
- A section title stands above its rows in both size and weight. It is never gray and never small caps. Rows are regular weight, because the section title is the bold thing.
- A description is one size smaller than its row title and uses the secondary color.
- Use one secondary gray. Two grays that are almost the same are a bug.
- Use weights 400, 500 and 600 only. Set a floor of about 13px, and don't make small text smaller.

## Spacing groups things

- Use one spacing scale on a 4px grid, named by role: tight, inline, stack, section and pane. A roomier look then changes values, not call sites.
- Space separates groups. Hairlines can still separate rows in dense, text-heavy lists. Don't remove list lines just to look airy, and don't make rows taller to fix crowding between groups.
- Give a section title room above it, and keep it close to its first row.
- Give any list of more than about 6 rows section headings.
- Cap the width of reading text, at about 700 to 900px with fixed gutters. Match the app the owner compares yours to.
- Align an icon to the line box of its text. Don't nudge it with pixel margins.

## Controls and layout

- Make inline actions (copy, edit, retry, resume) icon buttons with tooltips, not words.
- Give each view one primary action. Put rare or destructive actions in an overflow menu.
- Build settings from flat rows on hairlines, with sections in a side list and the content beside it. Every settings page uses that layout.
- Fold a side panel's content into the main view before you add a column. A line of chips under the input or a gear in the header can do it. In a narrow window, the detail view replaces the list and gets a Back button. Don't squeeze both views in.
- Lead each row with a state glyph. "Needs you" holds only what needs the reader, such as questions and failures. Finished work goes elsewhere.
- Center the input of an empty chat or compose screen under a short greeting.
- On a phone, stay native. Use the system tab bar, lists, menus and gestures. A desktop look does not carry over row by row.

## Simplify before you add

- Before you propose a new screen, tab, column or setting, look for something to fold in or remove. Owners accept simplifications far more often than new places.
- Before you finish a screen, imagine it without its busiest element. If nothing gets harder to understand or do, remove the element and repeat the test.
- Replace things completely. Delete the old component, its styles and its route in the same change.

## One set of components, kept by checks

- Build screens only from shared components. When one doesn't fit, change the component so that every screen moves with it. Don't override it locally.
- Take every icon from one set, at one stroke width and one size per use.
- When you remove a pattern, add a check in the same change so the pattern can't return. The check can be a lint rule, a banned import or a count that only goes down. The **encode** skill covers how.
- For a refactor that must not change the look, pixel-diff the app before and after. For a visible change, show before and after pictures.

## Review a screen

Check the real screen with real content, in light and dark, at narrow and wide widths:

- **Contrast.** Body text has a contrast ratio of at least 4.5:1 with its background. Large text and icons have at least 3:1.
- **Color.** A status keeps its color on every screen, and a shape or a word carries the same meaning.
- **Focus.** Every control, including a text field, shows keyboard focus. Focus moves in reading order.
- **Targets.** A target is at least 44 points on a touch screen and 24px with a pointer. Extend the hit area when the visible shape is smaller. Inline actions inside text can be smaller.
- **Actions.** Anything that acts when pressed looks like it does: an icon button, a button shape, a chevron or a hover fill. A status never looks pressable.
- **States.** Loading and disabled states exist. Pending shows on the control that was pressed.
- **Overflow.** The reader can see the full text of a cut title somewhere. Content that scrolls under a bar has a fade or a fill over it.
- **Screen reader.** Headings and groups follow the layout. Every icon button has a name, and every set of choices is named by its question.

Confirm each finding in the code. Then report where it is, how bad it is and the specific fix. Suggest fixes before a redesign. Don't report a choice that the project made on purpose, such as its font or type sizes.

## Run a design pass

1. Start from the owner's own words and screenshots. Read their earlier picks and rejections.
2. Measure. Count the text styles, weights, spacing values and colors in use. Screenshot the reference app at the same scale and compare numbers.
3. Ask the one question that would change the direction most, and recommend an answer. Keep working on the recommended answer while you wait. After that, ask one question at a time with the **grill-me** skill.
4. Mock Today and New side by side on the real app with fake data, not a redrawing. Number each change. Check dark and light, narrow and wide.
5. Take the owner's picks in small steps, and read their reactions literally. Redo the round when they push back. Build only after a clear yes.
6. Build the foundation first. Change the shared tokens so that the whole app moves at once. Then split the screens into areas, with each file owned by one area. Then rename to roles and add the check. Release when every area has landed.
7. After the release, sweep the app without changing it. Send clear fixes straight to the area that owns them. Rank the open choices for the owner, each with a picture and a recommendation. Keep ideas that reorganize the app in a round of their own.
