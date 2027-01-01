-- Automatically generated from known localisations from Ace2 Talented.
-- translators: feel free to update/enhance

local L =  LibStub:GetLibrary("AceLocale-3.0"):NewLocale("Talented", "ruRU")
if not L then return end

L["Talented - Talent Editor"] = "Talented - Редактор талантов"

L["Icon offset"] = "Смещение значков"
L["Distance between icons."] = "Расстояние между значками талантов."
L["Frame scale"] = "Масштаб окна"
L["Overall scale of the Talented frame."] = "Общий масштаб окна Talented."

L["Options"] = "Настройки"
L["General Options for Talented."] = "Основные настройки Talented"
L["Always edit"] = "Всегда редактировать"
L["Always allow templates and the current build to be modified, instead of having to Unlock them first."] = "Всегда позволять редактировать шаблоны и текущий набор толантов, вместо того, чтобы в первую очередь разблокировать их."
L["Confirm Learning"] = "Подтверждать обучение"
L["Ask for user confirmation before learning any talent."] = "Спрашивать подтверждения пользователя при изучении каждого таланта."
L["Always try to learn talent"] = "Всегда пытаться выучить талант"
L["Always call the underlying API when a user input is made, even when no talent should be learned from it."] = "Всегда вызывать API для обучения талантов, даже если в результате этого вызова не должно быть ничего выучено."
L["Talent cap"] = "Лимит талантов"
L["Restrict templates to a maximum of %d points."] = "Ограничить количество очков талантов в шаблонах до %d"
L["Level restriction"] = "Ограничение по уровню"
L["Show the required level for the template, instead of the number of points."] = "Показывать требуемый для шаблона уровень персонажа вместо количества очков талантов."
L["Hook Inspect UI"] = "Интеграция в ИП осмотра"
L["Hook the Talent Inspection UI."] = "Интеграция с UI осмотра талантов."
L["Output URL in Chat"] = "Выврд ссылки в чат"
L["Directly outputs the URL in Chat instead of using a Dialog."] = "Прямой вывод URL-ссылки в чат, с помощью диалога."

L["Standard templates (preliminary)"] = "Стандартные шаблоны (предварительные)"
L["Preliminary: do not rely on it blindly!"] = "Предварительная версия: не полагайтесь слепо!"
L["Please suggest improvements in the comments."] = "Предлагайте улучшения в комментариях."
L["The standard templates are a first version. Their talents and glyphs may be wrong or not the best ones for you, so check them before you use them. What would you change? Write it in the comments on Warperia or as an issue on GitHub."] = "Стандартные шаблоны - это первая версия. Таланты и символы в них могут быть ошибочными или не лучшими для вас, поэтому проверьте их перед использованием. Что бы вы изменили? Напишите в комментариях на Warperia или создайте issue на GitHub."
L["Inspected Characters"] = "Осмотренные персонажи"
L["Edit template"] = "Редактировать шаблон"
L["Edit talents"] = "Редактировать таланты"
L["Toggle edition of the template."] = "Переключить редактирование шаблона"
L["Toggle editing of talents."] =  "Переключает режим редактирования талантов."

L["Templates"] = "Шаблоны"
L["Actions"] = "Действия"
L["You can edit the name of the template here. You must press the Enter key to save your changes."] = "Здесь вы можете изменить название шаблона. Для сохранения изменений нажмите Enter."
L["There is already a template named \"%s\" for this class. Please enter another name."] = "Для этого класса уже есть шаблон с именем \"%s\". Введите другое имя."

L["Remove all talent points from this tree."] = "Удалить все очки талантов из этой ветки."
L["Take back the last change"] = "Отменить последнее изменение"
L["%s (%d)"] = "%s (%d)"
L["Level %d"] = "Уровень %d"
L["%d/%d"] = "%d/%d"
L["You have %d talent |4point:points; left"] =  "У вас осталось %d |4очко:очков; талантов"
L["Are you sure that you want to learn \"%s (%d/%d)\" ?"] = "Вы уверены, что хотите выучить \"%s (%d/%d)\" ?"
L["Do you want to apply the template \"%s\" (%s)? This spends %d talent |4point:points;."] = "Применить шаблон \"%s\" (%s)? Будет потрачено очков талантов: %d"

L["Switch to this Spec"] = "Сменить на этот спек"
L["View Pet Spec"] = "Просмотреть спек питомца"

L["New Template"] =  "Новый шаблон"
L["Empty"] = "Пустой"

L["Apply template"] = "Применить шаблон"
L["Copy template"] = "Копировать шаблон"
L["Delete template"] = "Удалить шаблон"
L["Set as target"] = "Сделать целью"
L["Clear target"] = "Очистить цель"
L["Compare with"] = "Сравнить с"
L["Stop comparing"] = "Закончить сравнение"
L["%d |4difference:differences; from %s"] = "Различий: %d (%s)"

L["Sorry, I can't apply this template because you don't have enough talent points available (need %d)!"] = "Невозможно применить данный шаблон, так как у вас недостаточно очков талантов (нужно %d)!"
L["Sorry, I can't apply this template because it doesn't match your pet's class!"] = "К сожалению, я не могу применить этот шаблон, поскольку он не соответствует классу вашего питомца!"
L["Sorry, I can't apply this template because it doesn't match your class!"] = "К сожалению, я не могу применить этот шаблон, поскольку он не соответствует с вашим классом!"
L["Nothing to do"] = "Ничего не делать"

L["Inspection of %s"] = "Осмотр %s"
L["Copy of %s"] = "Копия %s"
L["Target: %s"] = "Цель: %s"
L["Imported"] = "Импортировано"

L["The given template is not a valid one!"] = "Полученный шаблоны не верен!"
L["Error while applying talents! some of the request talents were not set!"] = "Ошибка при применении талантов! Некоторые требуемые таланты не были установлены!"
L["Error! Talented window has been closed during template application. Please reapply later."] = "Ошибка! Talented был закрыт во время применения талантов. Повторите операцию позже."
L["Template applied successfully, %d talent points remaining."] = "Шаблон применен успешно, осталось %d очков талантов."
L["\"%s\" does not appear to be a valid URL!"] = "\"%s\" не является подходящей ссылкой!"

L["Import template ..."] = "Импортировать шаблон ..."
L["Enter the complete URL of a template from Blizzard talent calculator or wowhead."] = "Вставьте полную ссылку на шаблон талантов, полученную в калькуляторе Blizzard или wowhead"

L["Export template"] = "Экспорт шаблона"
L["Send to ..."] = "Отослать ..."
L["Enter the name of the character you want to send the template to."] = "Введите имя персонажа, которому вы хотите послать шаблон."
L["Do you want to add the template \"%s\" that %s sent you ?"] = "Вы хотите добавить шаблон \"%s\", полученный от %s ?"

L["Options ..."] = "Настройки ..."

L["URL:"] = "URL:"
L["Talented has detected an incompatible change in the talent information that requires an update to Talented. Talented will now Disable itself and reload the user interface so that you can use the default interface."] = "Talented обнаружил несовместимые перемены в информации талантах, что требует обновления Talented. В данный момент Talented отключился и обновит пользовательский интерфейс для того чтобы вы смоглибы использовать стандартное окно талантов."
L["WARNING: Talented has detected that its talent data is outdated. Talented will work fine for your class for this session but may have issue with other classes. You should update Talented if you can."] = "Внимание: Talented обнаружил что его данные по талантам устарели. Он будет продолжать работать для вашего класса в данной сессии, но, возможно, проблема с другими классами. Вы должны обновить Talented если есть возможность."
L["View glyphs of alternate Spec"] = "Просмотреть символы альт спека"
L["Click on a slot to choose a glyph."] = "Щелкните по ячейке, чтобы выбрать символ."
L[" (alt)"] = " (альт)"

L["Lock frame"] = "Закрепить окно"
L["Can not apply, unknown template \"%s\""] = "Не может применяться, неизвестно шаблон \"%s\""

L["Glyph frame policy on spec swap"] = "Поведение окна символов при смене спека"
L["Select the way the glyph frame handle spec swaps."] = "Выберите поведение окна символов при смене спека."
L["Keep the shown spec"] = "Оставить отображаемый спек"
L["Swap the shown spec"] = "Сменить отображаемый спек"
L["Always show the active spec after a change"] = "Всегда показывать активный спек после изменений"

L["General options"] = "Общиие настройки"
L["Glyph frame options"] = "Настройка окна символов"
L["Display options"] = "Настройка вида"
L["Add bottom offset"] = "Добавить смещение кнопки"
L["Add some space below the talents to show the bottom information."] = "Добавляет немного места под талантами, чтобы показать нижнюю информации."

L["Right-click to activate this spec"] = "Правый клик, чтобы активировать этот набор талантов"
L["The following templates are damaged. They stay saved, but Talented can't show them:"] = "Следующие шаблоны повреждены. Они остаются сохранёнными, но Talented не может их показать:"
L["The template '%s' had inconsistencies and has been fixed. Please check it before applying."] = "В шаблоне '%s' были ошибки, они исправлены. Проверьте его перед применением."
