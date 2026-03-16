pragma Singleton

import QtQuick

QtObject {
    id: root

    // ── Projects ──────────────────────────────────────────────────────────────
    // hasGithub: false  => skips all gh/PR/issue fetches, shows "local only" badge
    // tagLayout cmds    => passed to `mango -d spawn <cmd>` on the given tag
    //                      use {dir} as a placeholder for the project directory
    //
    // Tag layout convention:
    //   1 = Browser + Terminal
    //   2 = Editor (project dir) + Nautilus
    //   3 = Terminal in project dir
    //   4 = Empty / free workspace

    readonly property var projects: [
        {
            name:      "Null-QS",
            dir:       "/home/shozikan/Projects/Null/Null-QS",
            hasGithub: false,
            remote:    "",
            accent:    "#7d9e7d",
            icon:      "\uE4C6",
            tagLayout: [
                { tag: 1, cmds: ["helium", "foot"] },
                { tag: 2, cmds: ["code {dir}", "foot -D {dir}"] },
                { tag: 3, cmds: ["foot -D {dir}"] },
                { tag: 4, cmds: [] }
            ]
        },
        {
            name:      "Project Two",
            dir:       "/home/shozikan/Projects/Two",
            hasGithub: true,
            remote:    "shozikan/project-two",
            accent:    "#7d9e9e",
            icon:      "\uE2AC",
            tagLayout: [
                { tag: 1, cmds: ["helium", "foot"] },
                { tag: 2, cmds: ["code {dir}", "foot -D {dir}"] },
                { tag: 3, cmds: ["foot -D {dir}"] },
                { tag: 4, cmds: [] }
            ]
        },
        {
            name:      "Project Three",
            dir:       "/home/shozikan/Projects/Three",
            hasGithub: true,
            remote:    "shozikan/project-three",
            accent:    "#9e8e7d",
            icon:      "\uE2AC",
            tagLayout: [
                { tag: 1, cmds: ["helium", "foot"] },
                { tag: 2, cmds: ["code {dir}", "foot -D {dir}"] },
                { tag: 3, cmds: ["foot -D {dir}"] },
                { tag: 4, cmds: [] }
            ]
        },
        {
            name:      "Project Four",
            dir:       "/home/shozikan/Projects/Four",
            hasGithub: true,
            remote:    "shozikan/project-four",
            accent:    "#9e7d8e",
            icon:      "\uE2AC",
            tagLayout: [
                { tag: 1, cmds: ["helium", "foot"] },
                { tag: 2, cmds: ["code {dir}", "foot -D {dir}"] },
                { tag: 3, cmds: ["foot -D {dir}"] },
                { tag: 4, cmds: [] }
            ]
        }
    ]
}
