# roblox-ui-kit

مكتبة واجهات مستخدم للعبة روبلوكس بلغة Luau: أزرار ولوحات ومفاتيح تبديل
ومنزلقات وخانات نص وإشعارات Toast، مع ثيمات داكنة وفاتحة قابلة للتبديل
أثناء التشغيل، وحسابات تحجيم متجاوبة تجعل الواجهة الواحدة تعمل على
الجوال والتابلت والكمبيوتر.

## التثبيت

عبر Wally أضف إلى `wally.toml`:

```toml
[dependencies]
roblox-ui-kit = "6afe/roblox-ui-kit@1.0.0"
```

أو عبر Rojo: شغّل `rojo serve` في هذا المستودع وسيُزامَن المثال التجريبي
إلى Studio مباشرة.

## مثال سريع

```lua
local UIKit = require(game.ReplicatedStorage["roblox-ui-kit"])
local theme = UIKit.Theme.new() -- الثيم الداكن افتراضيًا
local ui = UIKit.Components.create(theme)

ui:Button({
	Text = "العب",
	Parent = screenGui,
	OnActivated = function()
		print("بدأت اللعبة")
	end,
})

theme:Toggle() -- التبديل بين الداكن والفاتح، وتتحدث كل المكونات تلقائيًا
```

التوثيق الكامل بالإنجليزية في [README.md](README.md)، والمثال الكامل في
`examples/Example.client.luau`.

## الترخيص

MIT © Mohammed Alshehri
