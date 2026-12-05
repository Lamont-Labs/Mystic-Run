# Runner rhythm benchmark

## Findings and boundaries

- [Subway Surfers by SYBO, licensed web version](https://poki.com/en/g/subway-surfers): inspected the live opening and played the initial lane sequence in the browser. Large, clearly bounded obstacles distinguished active lanes from open ones. The developer's web edition documents dedicated move, jump, roll and hoverboard gestures. Coin lines give an optional reason to take a harder path rather than simply stay safe.
- [Temple Run 2 by Imangi](https://imangistudios.com/thegames/temple-run-2/): the studio documents turns, jumps, slides, cliffs and specialized traversal. The hosted browser version reached its loader during this check; claims about the mechanics come from the creator and are not measurements of the live course.
- [Minion Rush by Gameloft](https://mkt-web.gameloft.com/en/game/despicable-me-2): its official description emphasizes discrete missions and changing situations over raw speed alone. This is a reference for a future run-objective pass, not functionality added here.
- [REA](https://github.com/morluto/rea) 7.0.0 ran locally with its verified JADX bridge and successfully inspected the owner-published Mystic Run APK package. Its isolated web capture could not navigate to either reference game page before capturing gameplay. The hosted browser manual check was separate from REA. No competitor Android binaries, proprietary code, extracted assets, or claimed competitor timings were used.

## Applied in Mystic Run

A seeded shuffle cycles each eligible encounter pattern before reuse and prevents adjacent repeats, including at the boundary between shuffle cycles. The initial authored phrases remain. Three original encounter patterns are added: an optional center vault for relics, alternating openings with time to switch lanes, and a chain of combat opportunities with a clean path around them. The original gesture behavior, saved progress, signing and Android package are untouched.

Using the same 64 seeds and 84 phrases per seed at a fixed 24 m/s, Endless rose from 59.6 to 65.0 distinct hazard stations per minute, and from 2.9 to 10.7 two-lane choice points per minute. These figures describe generated layouts, before secret-route or mission-end filtering. More choice points are not a claim about enjoyment or latency.

Run `godot --headless --path . --script res://tests/encounter_rhythm.gd` for the layout audit. It checks exact repetition for identical seeds, no adjacent reused patterns, open lanes, and a reachable hazard-free path using the stated lane-change and reaction budgets. It does not substitute for a player. Both scripted Knight and Gargoyle 60-second late trials completed without hits.

Next high-impact work: stronger hazard silhouettes at a distance and mid-run traversal that changes the action instead of just adding hazards.
