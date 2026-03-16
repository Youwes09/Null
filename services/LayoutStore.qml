pragma Singleton

import QtQuick

QtObject {
    id: root

    property string activeLayoutId: "home"

    readonly property var layouts: [
        {
            id:   "home",
            icon: "\uECD4",
            name: "Home",
            widgets: [
                { widgetType: "Clock",         col: 0,  row: 0, cols: 3, rows: 2 },
                { widgetType: "Weather",       col: 3,  row: 0, cols: 3, rows: 2 },
                { widgetType: "Media",         col: 0,  row: 2, cols: 6, rows: 2 },
                { widgetType: "QuickControls", col: 0,  row: 4, cols: 2, rows: 2 },
                { widgetType: "Todo",          col: 2,  row: 4, cols: 4, rows: 2 },
                { widgetType: "Calendar",      col: 6,  row: 0, cols: 6, rows: 4 },
                { widgetType: "Network",       col: 6,  row: 4, cols: 3, rows: 2 },
                { widgetType: "Battery",       col: 9,  row: 4, cols: 1, rows: 2 },
                { widgetType: "SystemMonitor", col: 10, row: 4, cols: 2, rows: 2 }
            ]
        },
        {
            id:   "tasks",
            icon: "\uE188",
            name: "Tasks",
            widgets: [
                { widgetType: "Todo",          col: 0,  row: 0, cols: 6, rows: 6 },
                { widgetType: "Reddit",        col: 6,  row: 0, cols: 6, rows: 3 },
                { widgetType: "Calendar",      col: 6,  row: 3, cols: 4, rows: 3 },
                { widgetType: "Clock",         col: 10, row: 3, cols: 2, rows: 2 },
                { widgetType: "Timer",         col: 10, row: 5, cols: 2, rows: 1 }
            ]
        },
        {
            id:   "hardware",
            icon: "\uE610",
            name: "Hardware",
            widgets: [
                { widgetType: "SystemMonitor", col: 0,  row: 0, cols: 5, rows: 3 },
                { widgetType: "Processes",     col: 0,  row: 3, cols: 5, rows: 3 },
                { widgetType: "CpuClock",      col: 5,  row: 0, cols: 3, rows: 3 },
                { widgetType: "Thermals",      col: 8,  row: 0, cols: 4, rows: 3 },
                { widgetType: "Network",       col: 5,  row: 3, cols: 4, rows: 3 },
                { widgetType: "DriveUsage",    col: 9,  row: 3, cols: 2, rows: 3 },
                { widgetType: "Battery",       col: 11, row: 3, cols: 1, rows: 3 }
            ]
        },
        {
            id:   "projects",
            icon: "\uE4C6",
            name: "Projects",
            widgets: [
                // Top row: heatmap left half, recent commits right half
                { widgetType: "GithubHeatmap",  col: 0,  row: 0, cols: 6, rows: 2 },
                { widgetType: "RecentCommits",  col: 6,  row: 0, cols: 6, rows: 2 },
                // Four equal project cards
                { widgetType: "ProjectCard", instanceIndex: 0, col: 0, row: 2, cols: 3, rows: 4 },
                { widgetType: "ProjectCard", instanceIndex: 1, col: 3, row: 2, cols: 3, rows: 4 },
                { widgetType: "ProjectCard", instanceIndex: 2, col: 6, row: 2, cols: 3, rows: 4 },
                { widgetType: "ProjectCard", instanceIndex: 3, col: 9, row: 2, cols: 3, rows: 4 }
            ]
        },
        {
            id:   "news",
            icon: "\uE344",
            name: "News",
            widgets: [
                { widgetType: "News",          col: 0,  row: 0, cols: 6, rows: 4 },
                { widgetType: "Todo",          col: 0,  row: 4, cols: 6, rows: 2 },
                { widgetType: "Calendar",      col: 6,  row: 0, cols: 4, rows: 4 },
                { widgetType: "Clock",         col: 6,  row: 4, cols: 2, rows: 2 },
                { widgetType: "Weather",       col: 8,  row: 4, cols: 2, rows: 2 },
                { widgetType: "QuickControls", col: 10, row: 0, cols: 2, rows: 2 },
                { widgetType: "Battery",       col: 10, row: 2, cols: 1, rows: 2 },
                { widgetType: "Network",       col: 11, row: 2, cols: 1, rows: 2 },
                { widgetType: "SystemMonitor", col: 10, row: 4, cols: 2, rows: 2 }
            ]
        }
    ]

    readonly property var activeLayout: {
        for (var i = 0; i < layouts.length; i++)
            if (layouts[i].id === activeLayoutId) return layouts[i]
        return layouts[0]
    }
}
