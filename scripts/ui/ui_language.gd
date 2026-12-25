class_name UiLanguage extends RefCounted
## The one list of languages and the rule for which one is used.
## Adding one: a column in data/i18n/strings.csv, its code here, a LANG_<CODE> row, and the
## generated .translation file in project.godot (internationalization/locale/translations). A language
## whose letters are not in the Latin fonts also needs its fonts (tools/fonts/subset.py, UiStyle.INTL).

const CODES: Array[String] = ["vi", "en", "zh", "ja", "ko", "th"]
## Used when the system language is none of CODES.
const WORLD := "en"

## Tests set this so they do not depend on the machine they run on; empty asks the system.
static var system_language := ""


static func default_for(system: String) -> String:
	return system if system in CODES else WORLD


## The saved choice, or else the system's language.
static func current() -> String:
	var system := system_language if not system_language.is_empty() else OS.get_locale_language()
	var saved := str(SaveManager.setting("language", default_for(system)))
	return saved if saved in CODES else default_for(system)


static func name_keys() -> Array:
	return CODES.map(func(code: String) -> String: return "LANG_" + code.to_upper())
