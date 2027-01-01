# Development metrics

One line per task, from T01 to T12. All dates are 2026-12-27, Brasília time.

| Task | Start | End | Commits | Tests (app / server) | Rejections | Reason for each |
|---|---|---|---|---|---|---|
| T01 App foundation | 03:23 | 03:31 | 7 | 27 / didn't exist | 0 | None recorded. PR review: not measured (it wasn't done before the merge) |
| T02 Base server | 03:31 | 03:36 | 9 | 27 / 23 | 5 | **Architecture:** an invalid parameter became an exception, not a `Result`. **PR:** no test proved that the request limit is per IP. **QA:** a coordinate in the path went to the log on a 404 response. **Commits:** the commit that fixed the log didn't cover the 429 response. **QA, 2nd round:** the same leak on the 429 response |
| T03 Bubble domain | 03:38 | 03:44 | 6 | 52 / 23 | 1 | **PR:** a distant place could appear closer to the person than a nearby one |
| T04 Map and location | 03:48 | 03:57 | 8 | 92 / 23 | 2 | **Architecture:** a system failure while getting the position escaped as an exception; widgets called data contracts without going through the ViewModel. **PR:** turning GPS on at first use didn't unlock location; the same exception left the screen searching forever |
| T05 Bubbles on the map | 03:59 | 04:12 | 10 | 124 / 23 | 3 | **Architecture:** fictional data from the server without the "Demo" badge; a certificate failure escaped `Result`; a widget opened the network directly. **PR:** "reduce motion" didn't work on iOS; missing badge; certificate failure; no test proved the icon over the photo. **QA, 2nd round:** no bubbles with the screen in landscape and text at 200%; duplicate icon when the photo fails |
| T06 Place panel | 04:15 | 04:29 | 9 | 150 / 23 | 2 | **PR:** list title unreadable when switching themes; "Open until" without the day for long periods. **Commits:** `129b692` doesn't compile on its own (left as is: history isn't rewritten, and `152d4e0` fixes it) |
| T07 Real time | 04:32 | 04:43 | 6 | 182 / 34 | 2 | **Architecture:** a location failure during use was swallowed. **PR:** a response after 10 s left the connection open |
| T08 Search | 04:47 | 07:16 | 7 | 224 / 34 | 1 | **PR:** an old result appeared with the new text; landscape ignored the camera cutout |
| T09 Explore and trips | 07:18 | 07:44 | 17 | 270 / 34 | 5 | **Architecture:** a widget called the repository directly; a saved place without the "Demo" badge. **PR:** missing badge; the back button overflowed in landscape with large text; the button disappeared with an active search. **Architecture, 2nd round:** a business rule inside the routes. **PR, 2nd round:** a place opened from a trip showed "0 m away"; the keyboard cut the search field on a small screen. **QA:** in landscape with the keyboard open, date, destination and search result didn't fit (fixed on the T10 branch) |
| T10 Assistant | 07:47 | 08:01 | 11 | 306 / 68 | 3 | **Architecture:** a TLS failure with the AI became a 500 error. **PR:** the "Demo" badge disappeared after the first question; "starting soon" for events many hours away. **Interface:** the badge disappeared; the answer opened at its end; the screen reader separated the reasons from the places |
| T11 Real sources | 08:05 | 08:11 | 7 | 310 / 136 | 1 | **PR:** cities without a time zone had no opening hours (e.g. Amsterdam); merging sources was slow with many places; no test proved that Ticketmaster only turns on with a key |
| T12 Finishing | 08:16 | 09:31 | 14 | 327 / 140 | 2 | **Interface:** light launch screen on an iPhone in dark theme. **PR:** `CONFERENCIA.md` said that Ticketmaster places have photos |
| **Total** | 03:23 | 09:31 | **111** | 327 / 140 | **27** | |

## How each number was obtained

- **Start and end:** date of the first and last commit of the task in `git log`. The start is the first commit, not the
  beginning of the work: part of the code was written before it.
- **Commits:** counted between the task's branch and the previous one in the stack. T01 adds up `feat/T01-fundacao-app` (4) and
  `fix/T01-ajustes-do-qa` (3). The 7 commits that prepared the project and the harness are left out.
- **Tests:** running total at the last commit of each task, not the tests created in it. Measured while writing this
  document, with `flutter test` and `dart test` on a copy of each branch; all passed. The end-to-end test on the
  emulator (`integration_test`) is not counted.
- **Rejections:** subagent verdicts recorded in the session. Each verdict of "rejected" or "not approved", with a
  "failed" item in QA, or a commit validation that pointed out a problem without an OK, counts as 1. One verdict may have
  more than one reason, and the same defect may appear in more than one verdict.

## What the table doesn't count

- **Pause in T08:** there are no commits between 04:50 and 07:16. The session's usage limit was reached at 04:50 and
  released at 07:10. The T08 interval is not working time.
- **Fixes requested without a verdict:** the interface reviews of T04, T05, T06, T08 and T09 listed fixes but didn't
  say "rejected". The QA of T01 approved the criteria and pointed out a cut title, fixed in T01 itself.
- **`verify.sh full`:** failed once in T12, because the end-to-end tests had no assertion of their own. Five
  commits in the history (`7922b88` to `432c61e`) fail the architecture check because of that; `cae023b` fixes it.

## Not measured

- Working time per task and the time each one actually started.
- Cost and tokens per task.
- PR review of T01: `pr-reviewer` didn't run on it before the merge into `main`.
- Result of the check on GitHub, including the iOS build.
- Building the Docker image and use with real AI and Ticketmaster keys.
