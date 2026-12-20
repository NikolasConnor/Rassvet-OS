import QtQuick
import QtQuick.Window

Window {
    id: root
    width: 1280
    height: 800
    visible: true
    visibility: Window.FullScreen
    color: "#e9e6de"
    title: "Рассвет"

    property string page: "home"
    property string activeApp: ""
    property string clockText: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateText: Qt.formatDateTime(new Date(), "dddd, d MMMM")

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            root.clockText = Qt.formatDateTime(new Date(), "HH:mm")
            root.dateText = Qt.formatDateTime(new Date(), "dddd, d MMMM")
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#e9e6de"

        Rectangle {
            id: topBar
            anchors.top: parent.top
            width: parent.width
            height: 42
            color: "#20221f"

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 26
                anchors.verticalCenter: parent.verticalCenter
                text: "РАССВЕТ"
                color: "#f4f1e9"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                font.letterSpacing: 2.2
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 28
                anchors.verticalCenter: parent.verticalCenter
                text: root.clockText + "    " + root.dateText
                color: "#d8d5cc"
                font.pixelSize: 12
            }
        }

        Item {
            anchors.top: topBar.bottom
            anchors.bottom: dock.top
            anchors.left: parent.left
            anchors.right: parent.right

            Column {
                anchors.left: parent.left
                anchors.leftMargin: Math.max(70, parent.width * 0.105)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 18
                visible: root.page === "home"

                Text {
                    text: "Добро пожаловать."
                    color: "#77766e"
                    font.pixelSize: 17
                }

                Text {
                    text: "Рассвет"
                    color: "#242621"
                    font.pixelSize: 76
                    font.weight: Font.Light
                    font.letterSpacing: -3
                }

                Rectangle {
                    width: 58
                    height: 3
                    color: "#b47b50"
                }

                Text {
                    width: 440
                    text: "Новая система начинается с чистого листа.\nЭто первая графическая оболочка Рассвет ОС."
                    color: "#65665f"
                    font.pixelSize: 17
                    lineHeight: 1.45
                }

                Text {
                    topPadding: 18
                    text: "ТЕХНИЧЕСКАЯ АЛЬФА  ·  0.1.0"
                    color: "#89877e"
                    font.pixelSize: 11
                    font.letterSpacing: 1.5
                }
            }

            Column {
                anchors.centerIn: parent
                width: Math.min(700, parent.width - 80)
                spacing: 22
                visible: root.page === "apps"

                Text {
                    text: "Приложения"
                    color: "#242621"
                    font.pixelSize: 42
                    font.weight: Font.Light
                }

                Text {
                    text: "Базовые инструменты системы"
                    color: "#77766e"
                    font.pixelSize: 15
                }

                Grid {
                    columns: 2
                    spacing: 12

                    Repeater {
                        model: [
                            {name: "Настройки", detail: "Параметры системы", key: "settings"},
                            {name: "Файлы", detail: "Файловый менеджер — в разработке", key: "files"},
                            {name: "Терминал", detail: "Командная строка — в разработке", key: "terminal"},
                            {name: "О системе", detail: "Версия и сведения", key: "about"}
                        ]

                        delegate: Rectangle {
                            width: 320
                            height: 88
                            radius: 8
                            color: appMouse.containsMouse ? "#f8f6f0" : "#f1eee7"
                            border.color: "#d8d4ca"
                            border.width: 1

                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6

                                Text {
                                    text: modelData.name
                                    color: "#282a25"
                                    font.pixelSize: 16
                                    font.weight: Font.Medium
                                }
                                Text {
                                    text: modelData.detail
                                    color: "#77766e"
                                    font.pixelSize: 12
                                }
                            }

                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    root.page = modelData.key
                                    root.activeApp = modelData.name
                                }
                            }
                        }
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                width: Math.min(620, parent.width - 80)
                spacing: 18
                visible: root.page === "settings" || root.page === "about" || root.page === "files" || root.page === "terminal"

                Text {
                    text: root.page === "settings" ? "Настройки" :
                          root.page === "about" ? "О системе" :
                          root.page === "files" ? "Файлы" : "Терминал"
                    color: "#242621"
                    font.pixelSize: 42
                    font.weight: Font.Light
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: "#d4d0c6"
                }

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    color: "#62635c"
                    font.pixelSize: 16
                    lineHeight: 1.5
                    text: root.page === "settings" ? "Рассвет ОС 0.1.0-alpha\n\nЯзык интерфейса: русский\nГрафическая среда: Wayland / Weston\nАрхитектура текущей сборки: x86_64\n\nСистемные переключатели и управление устройствами будут подключены в следующих этапах." :
                          root.page === "about" ? "Рассвет ОС — независимая Linux-платформа.\n\nВерсия: 0.1.0-alpha\nОснова: Debian Bookworm\nСеанс: Wayland / Weston\nСтатус: техническая альфа" :
                          root.page === "files" ? "Файловый менеджер ещё не подключён. Сейчас это экран-заглушка оболочки." :
                          "Терминал пока не встроен в графическую оболочку. Системная консоль доступна отдельно."
                }

                Rectangle {
                    width: 130
                    height: 42
                    radius: 6
                    color: "#292b26"

                    Text {
                        anchors.centerIn: parent
                        text: "На главный экран"
                        color: "#f4f1e9"
                        font.pixelSize: 12
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.page = "home"
                    }
                }
            }
        }

        Rectangle {
            id: dock
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 22
            width: 300
            height: 62
            radius: 12
            color: "#f8f6f0"
            border.color: "#d5d1c7"
            border.width: 1

            Row {
                anchors.centerIn: parent
                spacing: 12

                Repeater {
                    model: [
                        {label: "Домой", key: "home"},
                        {label: "Приложения", key: "apps"},
                        {label: "Настройки", key: "settings"}
                    ]

                    delegate: Rectangle {
                        width: 84
                        height: 42
                        radius: 7
                        color: root.page === modelData.key ? "#e5e0d5" : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: "#343630"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.page = modelData.key
                        }
                    }
                }
            }
        }
    }
}
