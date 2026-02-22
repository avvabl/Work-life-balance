# User Journeys

## Journey 1: Layla Submits PTO — Happy Path

**Opening Scene:** It's Sunday evening. Layla wants to take a week off next month to visit family. In the old world, she'd open Slack, message her lead asking "is anyone else off that week?", count days since her last PTO on her fingers, check if there's anything on the company calendar, and then submit through Clockify hoping for the best.

**Rising Action:** She opens WorkLifeBalance on her iPhone. Her dashboard immediately shows a green eligibility status — cooldown cleared, 0 pair group members with pending or approved leave that week. She taps "Request PTO" and the smart date picker loads. The dates she wants are all green. She selects her range — the live panel confirms: 5 business days, no holidays excluded, no pair conflicts, no events nearby. She submits.

**Climax:** The request lands in Carlos's queue already validated. He sees green across the board — no conflicts, no warnings. One tap: approved. Layla gets the notification before she's even closed the app.

**Resolution:** Layla books her flights that night. No Slack messages sent. No uncertainty. She trusted the system, and it delivered.

## Journey 2: Layla Submits Into a Yellow Zone — Advisory Warning Path

**Opening Scene:** Layla wants time off, but the smart date picker shows yellow on several of her dates — there's an event the following week, and her dates fall within the warning zone. She also notices her pair member, Dani, has pending PTO that overlaps by two days.

**Rising Action:** The constraint panel shows two warnings: "Event: Q1 Kickoff (Feb 24) — your dates fall within the advisory zone" and "Pair group: Dani has pending PTO Feb 18–20 (overlap)." Both are yellow — informational, not blocking. Layla reads the warnings, decides the overlap is only two days and she'll be back before the event. She submits anyway.

**Climax:** Carlos sees the request in his queue with two yellow warning badges. He reviews the context — sees Dani's overlap, sees the event proximity. He decides the two-day pair overlap is manageable since another team member covers that area, but he wants Layla back before the kickoff. He approves as-is and sends a quick Slack: "Approved — just make sure you're back for kickoff prep."

**Resolution:** The system surfaced the right information. Layla made her call, Carlos made his. No one was blocked. Human judgment prevailed with full context.

## Journey 3: Layla's Sick Day Extension — Paid to Unpaid Transition

**Opening Scene:** Layla's been out sick for 9 days. Her dashboard shows "1/10 sick days remaining." She wakes up on day 10 still unwell — this is her last paid sick day.

**Rising Action:** Day 11 arrives. Layla opens the app and sees "0/10 sick days remaining." She needs more time. She taps to submit a new request — she can choose either "Sick Leave (Unpaid)" or "PTO" to cover the additional days. She picks unpaid sick leave for 3 more days. The system shows a clear note: "This will be submitted as unpaid leave and requires approval." She submits. Her request goes to pending.

**Climax:** Layla takes the day off regardless — she's sick. Carlos sees the pending unpaid sick leave request. He checks with HR (Priya), and they agree 2 of the 3 days should be covered as paid under a special arrangement. Carlos edits the request — changes 2 days to paid sick leave and keeps 1 day as unpaid. He approves the edited request.

**Resolution:** Layla gets a notification: "Your request has been modified and approved — 2 days paid, 1 day unpaid." She sees exactly what changed. No back-and-forth needed. The system gave Carlos and Priya the flexibility to handle a real human situation without rigid rules getting in the way.

## Journey 4: Carlos Resolves a Pair Group Conflict

**Opening Scene:** Monday morning. Carlos opens his dashboard and sees two pending requests with yellow conflict badges. Layla and Dani — pair group members — both submitted PTO for the same week. The first-in-wins timestamp shows Layla submitted 3 hours before Dani.

**Rising Action:** Carlos taps into the conflict view. He sees both requests side by side — Layla's dates, Dani's dates, the overlap highlighted. The system shows him: "Pair group conflict: 4-day overlap. Layla submitted first (Sat 9:14 AM), Dani submitted second (Sat 12:30 PM)." Both requests are advisory-flagged, not blocked. Carlos reviews team coverage for that week.

**Climax:** Carlos decides the team can't lose both for the full week, but a partial overlap of 2 days is workable. He approves Layla's full request (first-in). He sends Dani's request back with context: "Hey Dani — Layla's off that full week. Can you shift to start Wednesday instead? Two days overlap is fine but the full week leaves us thin."

**Resolution:** Dani gets the notification with Carlos's note, adjusts her dates, resubmits. Carlos approves the revised request. Both team members get their time off, coverage is maintained, and the system facilitated the conversation without ever blocking anyone.

## Journey 5: Priya Sets Up the System — Super Admin Configuration

**Opening Scene:** It's January. Priya needs to configure WorkLifeBalance for the new year. New hires are starting, pair groups need updating, and the event calendar is set.

**Rising Action:** She opens the admin panel. First: holidays — the US Federal holidays are pre-loaded, she adds Eid as a custom holiday. EOY break is defaulted to last two weeks of December — she confirms it. Next: events — she creates "Q1 Kickoff" for February 24, sets the audience to "All Employees," and the system automatically generates the yellow zone (event + 1 week prior). She creates a smaller workshop event and targets it to only 5 specific employees — those 5 will see the yellow zone, others won't.

**Climax:** New employee onboarding: she creates profiles for 3 new hires — sets their emails, assigns pair groups, assigns Carlos as their admin. They'll log in via Google SSO and everything is ready. She also notices an approved PTO request from last month that needs correction — an employee was incorrectly given paid leave for what should have been unpaid. She edits the approved request directly, changes the type, and the employee is notified of the adjustment.

**Resolution:** The entire year's configuration took under 30 minutes. Priya trusts the constraint engine to enforce what she's set up. She won't need to touch the system again until next year's configuration — unless an escalation lands on her desk, which the system is designed to minimize.

## Journey Requirements Summary

| Journey | Key Capabilities Revealed |
|---------|--------------------------|
| Layla — Happy Path | Dashboard eligibility status, smart date picker, live constraint panel, one-tap approval, instant notifications |
| Layla — Yellow Zone | Advisory warnings (never blocking), event zones, pair group overlap display, admin contextual decision-making |
| Layla — Sick Extension | Sick day pool tracking, unpaid leave submission, request type flexibility, admin edit capability, modification notifications |
| Carlos — Pair Conflict | Conflict side-by-side view, submission timestamps, send-back with context, partial approval workflows |
| Priya — System Setup | Holiday management, EOY config, events with targeted audiences, user onboarding, post-approval request editing |

**Cross-cutting capabilities:**
- Advisory-only constraint model (warnings, never blocks)
- Admin/Super Admin request editing at any time (type changes, modifications)
- Employee notification on all changes
- Flexible approval flow: approve, send back, edit + approve, edit + send back
- Super Admin can edit approved requests retroactively
