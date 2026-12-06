# Визуальный стиль MtGram

Маскот — оригинальная фигура из сложенных плоскостей. Она меняет сгиб под вводом и отворачивается при запросе пароля. Масштаб, сетка и направление движения увязаны с формой, ввод остаётся на свободном поле.

| Направление | Поверхности | Компоновка |
|---|---|---|
| Бумага | Тёплая бумага, красные чернила, заголовки Georgia | Маскот слева в круглой рамке, форма справа. |
| Схема | Уголь, зелёный люминофор, Consolas | Вёрстка зеркальная. Маскот справа, квадратная рамка и более строгий ритм формы. |
| Север | Тёмно-синяя поверхность, холодный акцент, Segoe UI Variable | Графике выделено больше ширины. Наклонённая рамка формирует диагональ перехода к форме. |

Ориентиры и применение:

- Linear и Signal Desktop — читаемая иерархия, предсказуемые области навигации и сообщения без декоративной нагрузки. [Linear](https://linear.app/) · [Signal Desktop](https://signal.org/download/)
- Rive и подборка Awwwards — реакция формы на события, прерываемость движения и читаемые конечные позы. [Rive](https://rive.app/docs/runtimes/state-machines) · [Awwwards](https://www.awwwards.com/websites/animation/)
- Lottie и GSAP — подходы к управлению контурами и временем. Контуры клиента остаются в нативных Qt Quick Shapes. [Lottie](https://github.com/airbnb/lottie-web) · [GSAP MorphSVG](https://gsap.com/docs/v3/Plugins/MorphSVGPlugin/)
- Liquid Glass остаётся материалом Motion Lab и ориентиром для локальных интерфейсных поверхностей. Системный Segoe UI Variable обеспечивает вариативную типографику там, где он установлен. [Liquid Glass](https://www.apple.com/newsroom/2025/06/apple-introduces-a-delightful-and-elegant-new-software-design/) · [Qt font.variableAxes](https://doc.qt.io/qt-6/qml-qtquick-text.html#font.variableAxes-prop)

Три направления проверены как локальные компоненты Qt Quick. Полный интерфейс с живой сессией требует отдельной визуальной проверки.
