.pragma library

var chats = [
    {key: "mira", name: "Мира Волкова", time: "14:32", excerpt: "Тогда встречаемся у старой пристани.", portrait: 0, unread: 2, group: "Личные", note: "Фотограф · Архангельск"},
    {key: "horizon", name: "Редакция «Горизонт»", time: "13:58", excerpt: "Лена: Сверстала первый разворот.", portrait: 1, unread: 3, group: "Работа", note: "Редакционная группа"},
    {key: "nikita", name: "Никита Рейн", time: "12:41", excerpt: "Забронировал стол на пятницу.", portrait: 2, unread: 0, group: "Личные", note: "Личный чат"},
    {key: "routes", name: "Городские маршруты", time: "11:26", excerpt: "Новый выпуск о северных набережных", portrait: 3, unread: 0, group: "Работа", note: "Канал"},
    {key: "lena", name: "Лена Мартин", time: "10:12", excerpt: "Прислала подборку в папку.", portrait: 4, unread: 0, group: "Личные", note: "Личный чат"},
    {key: "saved", name: "Избранное", time: "Вчера", excerpt: "Список мест для поездки", portrait: 5, unread: 0, group: "Личные", note: "Личные заметки"}
]

var threads = {
    mira: [
        {author: "Мира Волкова", time: "14:24", text: "Нашла снимок с последней прогулки. Посмотри, какой свет был над водой.", out: false, media: false},
        {author: "Мира Волкова", time: "14:25", text: "Озеро у старой пристани", out: false, media: true},
        {author: "Вы", time: "14:28", text: "Вот это кадр. Давай вернёмся туда в субботу?", out: true, media: false},
        {author: "Мира Волкова", time: "14:32", text: "Тогда встречаемся у старой пристани.", out: false, media: false}
    ],
    horizon: [
        {author: "Лена Мартин", time: "13:43", text: "Поставила материалы о набережной в начало номера.", out: false, media: false},
        {author: "Вы", time: "13:46", text: "Хорошо. Проверь, пожалуйста, подписи к фотографиям.", out: true, media: false},
        {author: "Лена Мартин", time: "13:58", text: "Сверстала первый разворот. Подписи уже на месте.", out: false, media: false}
    ],
    nikita: [{author: "Никита Рейн", time: "12:41", text: "Забронировал стол на пятницу.", out: false, media: false}],
    routes: Array.from({length: 1200}, (_, index) => {
        const posts = [
            "Новый выпуск о северных набережных",
            "Зимний маршрут проходит вдоль реки. От старого моста до городской библиотеки — двадцать минут пешком.",
            "К экспозиции добавили карту бывших пристаней, схемы улиц и несколько дореволюционных снимков."
        ];
        return {author: "Городские маршруты", time: "11:26", text: posts[index % posts.length], out: false, media: false};
    }),
    lena: [{author: "Лена Мартин", time: "10:12", text: "Прислала подборку в папку.", out: false, media: false}],
    saved: [{author: "Вы", time: "Вчера", text: "Список мест для поездки", out: true, media: false}]
}
