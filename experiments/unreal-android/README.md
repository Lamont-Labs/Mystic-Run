# Mystic Run: Unreal Android engineering spike

**Source checkpoint, not a release.** Existing game baseline: Mystic Run 0.6.2 build 2015, source `2d4275ae5a079bf623bee040136c581647e47ffd`. Unreal fork branch `low-spec-android-2021`, observed head `835c2f0f81ade3dead2033f3a831a4ff1587b4bc`. This branch does not replace or edit Godot files.

The spike ports the core left/right/up/down and tap controls to a portable C++ rules core with a repeating Skybridge test route. The Unreal scene code references the baseline Knight, gateway and waystone meshes, staged from the exact existing revision. No third-party engine code, signing material, or external assets are included. This is not the full game. Animation, the other runners, expedition content, menus, progression, migration and production-quality materials are not ported. The Unreal adapter and import script have not run in Unreal yet. A reference pose is not animation parity.

## Reproduce on a licensed build computer

1. Set up the fork at the pinned revision on a computer with space for a complete source build. Follow the fork’s [compiler and Android toolchain documentation](https://github.com/call-me-sensei-app/unreal-engine/blob/low-spec-android-2021/docs/COMPILER_TOOLCHAIN.md). Inspect installers before running them. Do not add the engine, compiler, Android SDK, or any secrets to this Git repository.
2. Run `python3 Tools/stage_assets.py /path/to/mystic-run-repo`. Open this project with that Unreal editor and run `Tools/import_scene.py` using the editor Python plugin. Confirm the Knight came in as a skeletal mesh, the other two meshes imported, and `/Game/MysticBridge` exists. Confirm scales, facing, color/material fidelity and mobile lighting in the editor.
3. Cook and package Android ARM64 (ASTC); use the fork profile and its documented GLES settings. Build the same scene once in stock Unreal (remove the fork-only API call in a disposable checkout) for a controlled comparison. These are build-machine candidates, not install links.
4. Check a candidate signed with the original authorized key using `python3 Tools/check_update.py /path/to/build-tools /path/to/build2015.apk /path/to/candidate.apk`. This is not a signing script. No private key should go into the branch, Actions output, or release files.

## In-place update release gate

The release must use the original package **com.lamontlabs.knightgargoylewitch.dev**, original certificate, and a version code higher than the newest published release at packaging time. The candidate number in Config is provisional. Install the previous APK on a test device or emulator, create nonempty progress, then sideload the candidate **without uninstalling**. Verify progress and settings are present and writable after relaunch. Confirm movement, gestures, home/menu flow, original content, progression and the agreed scope on the candidate. Keep original Godot profile and previous-profile bytes intact; the spike never opens or migrates them, which is not proof of continuity. Same package and signer do not prove that Unreal can read Godot saves or support a rollback. In particular, do not publish the current spike as a replacement update. Check real device frame times, heat and visual quality on a sustained run before any engine decision.

Local checks: `g++ -std=c++17 -Wall -Wextra -Werror Tests/runner_test.cpp -o /tmp/mystic-rules && /tmp/mystic-rules`; `python3 -m unittest discover -s Tests`. These cover portable rules and APK gate fixtures, not the Unreal runtime, physical hardware, an APK, or a migration.
