pragma Singleton

import QtQuick

QtObject {
    readonly property var widgets: [
        { id: "clock",          name: "Clock",           category: "Time",         cols: 3,  rows: 2 },
        { id: "weather",        name: "Weather",         category: "Info",         cols: 4,  rows: 2 },
        { id: "media",          name: "Media",           category: "Media",        cols: 4,  rows: 2 },
        { id: "news",           name: "News",            category: "Info",         cols: 3,  rows: 3 },
        { id: "calendar",       name: "Calendar",        category: "Info",         cols: 4,  rows: 3 },
        { id: "quickcontrols",  name: "Quick Controls",  category: "System",       cols: 2,  rows: 2 },
        { id: "todo",           name: "To-Do",           category: "Productivity", cols: 4,  rows: 2 },
        { id: "timer",          name: "Timer",           category: "Productivity", cols: 2,  rows: 2 },
        { id: "reddit",         name: "Reddit",          category: "Social",       cols: 6,  rows: 3 },
        { id: "systemmonitor",  name: "System Monitor",  category: "System",       cols: 3,  rows: 3 },
        { id: "processes",      name: "Processes",       category: "System",       cols: 4,  rows: 4 },
        { id: "driveusage",     name: "Drive Usage",     category: "System",       cols: 3,  rows: 2 },
        { id: "battery",        name: "Battery",         category: "System",       cols: 2,  rows: 2 },
        { id: "cpuclock",       name: "CPU Clock",       category: "System",       cols: 2,  rows: 2 },
        { id: "thermals",       name: "Thermals",        category: "System",       cols: 2,  rows: 2 },
        { id: "network",        name: "Network",         category: "System",       cols: 3,  rows: 2 },
        { id: "githubbheatmap", name: "GitHub Heatmap",  category: "Projects",     cols: 6,  rows: 2 },
        { id: "recentcommits",  name: "Recent Commits",  category: "Projects",     cols: 6,  rows: 2 },
        { id: "projectcard",    name: "Project Card",    category: "Projects",     cols: 3,  rows: 4 }
    ]
}
