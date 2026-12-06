pragma ComponentBehavior: Bound

import QtQuick
import MtGram.Backend

Item {
    id: form
    required property Telegram backend
    required property Appearance appearance
    property bool choosingCountry: false
    readonly property bool typing: field.activeFocus && field.length > 0
    readonly property string stage: backend.stage
    readonly property bool acceptsInput: ["phone", "code", "email", "email-code", "password"].includes(stage)
    readonly property var countries: JSON.parse(backend.countries)
    readonly property string heading: ({
        starting: "Подключение", phone: "Войти в MtGram", code: "Код Telegram",
        email: "Электронная почта", "email-code": "Код из письма", password: "Пароль Telegram",
        qr: "Вход по QR", sync: "Загрузка чатов", failed: "Не удалось запустить клиент",
        "registration-required": "Нужен аккаунт Telegram", closing: "Закрытие сессии",
        closed: "Сессия закрыта", unsupported: "Вход требует другого способа"
    })[stage] ?? ""

    function submit() {
        if (form.backend.busy || !form.acceptsInput || field.length === 0)
            return
        const value = field.text
        form.backend.authenticate(form.stage, value)
        if (form.stage === "password")
            field.clear()
    }

    onStageChanged: {
        if (field)
            field.clear()
        choosingCountry = false
    }

    Column {
        id: formColumn
        x: Math.round((parent.width - width) / 2)
        width: Math.min(350, parent.width - 46)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 15

        Text {
            width: parent.width
            text: form.heading
            font.family: form.appearance.displayFamily
            font.pixelSize: 34
            font.weight: Font.DemiBold
            wrapMode: Text.WordWrap
            color: form.appearance.ink
        }

        Text {
            width: parent.width
            visible: text.length > 0
            text: ({
                phone: "Введите номер в международном формате.",
                code: "Введите код, полученный от Telegram.",
                qr: "Откройте Telegram на телефоне. В разделе «Устройства» выберите подключение устройства.",
                sync: "Telegram готовит список ваших чатов.",
                "registration-required": "Зарегистрируйте аккаунт в официальном приложении Telegram.",
                unsupported: "Завершите этот этап в официальном приложении и перезапустите MtGram."
            })[form.stage] ?? ""
            font.family: form.appearance.family
            font.pixelSize: 14
            wrapMode: Text.WordWrap
            color: form.appearance.muted
        }

        Action {
            appearance: form.appearance
            reduced: form.backend.reduced
            visible: form.stage === "phone" && form.countries.length > 0
            text: form.choosingCountry ? "Закрыть список стран" : "Код страны"
            onClicked: form.choosingCountry = !form.choosingCountry
        }

        ListView {
            id: countryList
            visible: form.choosingCountry
            width: parent.width
            height: visible ? 146 : 0
            clip: true
            model: form.countries

            delegate: Action {
                required property var modelData
                width: countryList.width
                appearance: form.appearance
                reduced: form.backend.reduced
                text: modelData.name + "  +" + modelData.code
                onClicked: {
                    field.text = "+" + modelData.code
                    form.choosingCountry = false
                    field.forceActiveFocus()
                }
            }
        }

        Rectangle {
            visible: form.acceptsInput && !form.choosingCountry
            width: parent.width
            height: 48
            color: form.appearance.panel
            border.color: field.activeFocus ? form.appearance.accent : form.appearance.line
            border.width: field.activeFocus ? 2 : 1

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: !field.text && !field.activeFocus
                text: ({phone: "+", email: "name@example.com", password: "Пароль"})[form.stage] ?? "Код"
                color: form.appearance.muted
                font.pixelSize: 15
            }

            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                color: form.appearance.ink
                selectionColor: form.appearance.accent
                selectedTextColor: form.appearance.accentInk
                font.family: form.appearance.family
                font.pixelSize: 16
                maximumLength: form.stage === "password" ? 1024 : 254
                clip: true
                readOnly: form.backend.busy
                selectByMouse: true
                Accessible.name: form.heading
                echoMode: form.stage === "password" ? TextInput.Password : TextInput.Normal
                inputMethodHints: form.stage === "password"
                    ? Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    : form.stage === "phone" ? Qt.ImhDialableCharactersOnly
                    : form.stage === "email" ? Qt.ImhEmailCharactersOnly : Qt.ImhPreferNumbers
                onAccepted: form.submit()
            }
        }

        Canvas {
            id: scan
            visible: form.stage === "qr" && String(form.backend.qr).length > 0
            width: 212
            height: visible ? width : 0
            Accessible.name: "QR-код входа в Telegram"
            readonly property var cells: String(form.backend.qr).split("\n")
            onCellsChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.fillStyle = "white"
                ctx.fillRect(0, 0, width, height)
                if (cells.length < 21)
                    return
                const pixel = Math.floor(width / (cells.length + 8))
                const x0 = Math.floor((width - pixel * cells.length) / 2)
                const y0 = Math.floor((height - pixel * cells.length) / 2)
                ctx.fillStyle = "#121212"
                for (let y = 0; y < cells.length; ++y)
                    for (let x = 0; x < cells.length; ++x)
                        if (cells[y][x] === "1")
                            ctx.fillRect(x0 + x * pixel, y0 + y * pixel, pixel, pixel)
            }
        }

        Row {
            visible: form.acceptsInput && !form.choosingCountry
            spacing: 9

            Action {
                appearance: form.appearance
                reduced: form.backend.reduced
                text: form.backend.busy ? "Отправка…" : "Продолжить"
                enabled: !form.backend.busy && field.length > 0
                primary: true
                onClicked: form.submit()
            }

            Action {
                appearance: form.appearance
                reduced: form.backend.reduced
                text: "Войти по QR"
                visible: form.stage === "phone"
                enabled: !form.backend.busy
                onClicked: form.backend.authenticate("qr", "")
            }
        }

        Text {
            visible: text.length > 0
            width: parent.width
            text: form.backend.error
            color: form.appearance.errorInk
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            font.family: form.appearance.family
            font.pixelSize: 14
        }
    }
}
