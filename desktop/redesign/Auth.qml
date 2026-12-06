pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as Template

Item {
    id: auth
    required property Theme tones
    property bool reduced: false
    property string step: "welcome"
    property bool countryOpen: false
    property string prefix: "+7"
    property bool invalid: false
    signal finished

    readonly property bool paper: tones.direction === 0
    readonly property bool editorial: tones.direction === 1
    readonly property bool atrium: tones.direction === 2
    readonly property bool allowsInput: step === "phone" || step === "code" || step === "password"

    function change(next) {
        step = next
        address.clear()
        countryOpen = false
        invalid = false
        if (allowsInput)
            address.forceActiveFocus()
    }

    function back() {
        if (countryOpen) countryOpen = false
        else if (step === "password") change("code")
        else if (step === "welcome") return
        else change("welcome")
    }

    function proceed() {
        if (step === "welcome") change("phone")
        else if (step === "phone" && address.text.replace(/[^0-9]/g, "").length >= 5) change("code")
        else if (step === "code" && address.text.length >= 4) change("password")
        else if (step === "password" && address.text.length >= 4) change("sync")
        else if (step === "sync") { change("success"); finished() }
        else invalid = true
    }

    SpringDriver {
        id: floatWing
        target: auth.step === "password" ? -16 : auth.countryOpen ? 14 : address.activeFocus && address.length > 0 ? 8 : 0
        reduced: auth.reduced
    }
    SpringDriver { id: turnWing; target: auth.step === "password" ? -34 : auth.step === "code" ? 7 : 0; reduced: auth.reduced }
    SpringDriver { id: artFold; target: auth.step === "welcome" ? 0 : 1; reduced: auth.reduced }

    Rectangle { anchors.fill: parent; color: auth.tones.canvas }

    Rectangle {
        id: illustration
        x: auth.paper ? 0 : auth.editorial ? auth.width * 0.49 : auth.width * 0.37
        y: auth.atrium ? 32 : 0
        width: auth.paper ? auth.width * 0.54 : auth.width - x - (auth.atrium ? 29 : 0)
        height: auth.height - (auth.atrium ? 64 : 0)
        color: auth.editorial ? "#2a2527" : auth.atrium ? "#cbdce8" : "#dfd2c1"
        radius: auth.atrium ? 20 : 0
        clip: true

        Image {
            id: courier
            source: "assets/courier.svg"
            sourceSize: Qt.size(960, 780)
            width: Math.min(illustration.width * (auth.editorial ? 1.00 : 1.08), illustration.height * 1.34)
            height: Math.min(illustration.height - 24, width * 520 / 640)
            x: (parent.width - width) / 2 + floatWing.value + (auth.atrium ? 35 : 0)
            y: (parent.height - height) / 2 - 9 * artFold.value
            fillMode: Image.PreserveAspectFit
            transform: Rotation {
                origin.x: courier.width * 0.53
                origin.y: courier.height * 0.51
                axis { x: 0; y: 1; z: 0 }
                angle: turnWing.value
            }
        }

        Rectangle {
            x: auth.editorial ? 31 : 45
            anchors.bottom: parent.bottom; anchors.bottomMargin: 36
            width: 47 + 54 * artFold.value
            height: 2
            visible: auth.step === "code" || auth.step === "sync"
            color: auth.editorial ? "#f4ad70" : auth.tones.brand
        }
    }

    Rectangle {
        id: login
        x: auth.paper ? auth.width * 0.54 : 0
        y: auth.atrium ? 95 : 0
        width: auth.paper ? auth.width * 0.46 : auth.editorial ? auth.width * 0.49 : auth.width * 0.53
        height: auth.atrium ? auth.height - 190 : auth.height
        color: auth.atrium ? auth.tones.paper : auth.tones.canvas
        radius: auth.atrium ? 19 : 0

        Column {
            id: fields
            width: Math.min(334, parent.width - 54)
            anchors.centerIn: parent
            spacing: 14

            IconButton {
                objectName: "authBack"
                visible: auth.step !== "welcome"
                tones: auth.tones; glyphName: "back"; text: "Назад"
                onClicked: auth.back()
            }

            Text {
                width: parent.width
                text: ({
                    welcome: "Ваши переписки", phone: "Номер телефона", code: "Код Telegram",
                    password: "Пароль Telegram", qr: "Вход по QR", sync: "Синхронизация",
                    success: "Всё готово"
                })[auth.step] || ""
                color: auth.tones.ink; font.family: auth.tones.family
                font.pixelSize: auth.editorial ? 36 : 42
                font.weight: Font.DemiBold; font.letterSpacing: -1.7
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: ({
                    welcome: "Войдите в Telegram, чтобы открыть чаты и сообщения в MtGram.",
                    phone: "Введите номер, связанный с вашим аккаунтом Telegram.",
                    code: "Введите код, полученный в Telegram.",
                    password: "Введите пароль двухэтапной проверки.",
                    qr: "QR для входа появится при подключении к Telegram.",
                    sync: "Загружаем настройки и список чатов."
                })[auth.step] || ""
                visible: text.length > 0
                color: auth.tones.muted; font.family: auth.tones.family; font.pixelSize: 14
                lineHeight: 1.16; wrapMode: Text.WordWrap
            }

            Rectangle {
                objectName: "countryButton"
                visible: auth.step === "phone"
                width: parent.width; height: 38
                radius: 8; color: auth.tones.paper; border.color: auth.tones.stroke
                Text {
                    x: 11; anchors.verticalCenter: parent.verticalCenter
                    text: "Код страны  " + auth.prefix
                    color: auth.tones.ink; font.family: auth.tones.family; font.pixelSize: 13
                }
                Glyph {
                    anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                    name: "down"; width: 16; height: 16; ink: auth.tones.muted
                }
                TapHandler { onTapped: auth.countryOpen = !auth.countryOpen }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }

            Row {
                visible: auth.step === "phone" && auth.countryOpen
                spacing: 14
                Repeater {
                    model: [{country: "Россия", code: "+7"}, {country: "Германия", code: "+49"},
                            {country: "Беларусь", code: "+375"}]
                    delegate: Item {
                        id: code
                        required property var modelData
                        objectName: "country-" + code.modelData.code
                        width: dial.implicitWidth + 8; height: 23
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: dial.text
                        function select() { auth.prefix = code.modelData.code; auth.countryOpen = false }
                        Accessible.onPressAction: select()
                        Keys.onReturnPressed: select()
                        Text {
                            id: dial
                            anchors.centerIn: parent
                            text: code.modelData.country + " " + code.modelData.code
                            color: auth.tones.brand; font.family: auth.tones.family; font.pixelSize: 12
                        }
                        TapHandler { onTapped: code.select() }
                    }
                }
            }

            Rectangle {
                visible: auth.allowsInput
                width: parent.width; height: 46
                radius: 9; color: auth.tones.paper
                border.color: auth.invalid || address.activeFocus ? auth.tones.brand : auth.tones.stroke

                Text {
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    visible: !address.length
                    text: auth.step === "phone" ? "Номер телефона" : auth.step === "code" ? "Код" : "Пароль"
                    color: auth.tones.faint; font.family: auth.tones.family; font.pixelSize: 14
                }
                TextInput {
                    id: address
                    objectName: "authField"
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                    color: auth.tones.ink
                    font.family: auth.tones.family; font.pixelSize: 15
                    echoMode: auth.step === "password" ? TextInput.Password : TextInput.Normal
                    inputMethodHints: auth.step === "password" ? Qt.ImhHiddenText | Qt.ImhSensitiveData : Qt.ImhDialableCharactersOnly
                    verticalAlignment: TextInput.AlignVCenter
                    selectByMouse: true
                    Accessible.name: auth.step === "password" ? "Пароль" : "Номер или код"
                    onTextChanged: auth.invalid = false
                    onAccepted: auth.proceed()
                }
            }

            Text {
                visible: auth.invalid
                text: "Проверьте введённые данные."
                color: auth.tones.brand; font.family: auth.tones.family; font.pixelSize: 13
            }

            Template.Button {
                id: advance
                objectName: "authAdvance"
                width: parent.width; height: 44
                visible: auth.step !== "qr" && auth.step !== "success"
                text: auth.step === "sync" ? "К перепискам" : auth.step === "welcome" ? "Войти по номеру" : "Продолжить"
                hoverEnabled: true

                background: Rectangle {
                    radius: 9
                    color: advance.hovered ? Qt.lighter(auth.tones.brand, 1.10) : auth.tones.brand
                    border.color: auth.tones.ink; border.width: advance.activeFocus ? 1 : 0
                }
                contentItem: Text {
                    verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                    text: advance.text; color: auth.tones.inverse; font.family: auth.tones.family
                    font.pixelSize: 14; font.weight: Font.DemiBold
                }
                onClicked: auth.proceed()
            }

            Item {
                visible: auth.step === "welcome"
                width: parent.width; height: 31
                objectName: "authQr"
                Glyph {
                    x: 5; anchors.verticalCenter: parent.verticalCenter
                    name: "qr"; width: 20; height: 20; ink: auth.tones.brand
                }
                Text {
                    x: 34; anchors.verticalCenter: parent.verticalCenter
                    text: "Войти по QR"; color: auth.tones.brand; font.family: auth.tones.family
                    font.pixelSize: 13; font.weight: Font.DemiBold
                }
                TapHandler { onTapped: auth.change("qr") }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }

            Glyph {
                visible: auth.step === "qr"
                name: "qr"; width: 94; height: 94; ink: auth.tones.brand
            }
        }
    }
}
