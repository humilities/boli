# boli

Kitty 上的液态玻璃。折射做在 Hyprland 插件里，终端只负责把字画在玻璃上面。

上游是 [hyprliquid](https://github.com/zaregototsukai/hyprliquid) 的 `4bbb702`（适配 Hyprland 0.56，不要用已经改到 0.57 的 main）。这份仓库只放我们改过的着色器和切换脚本。

## 中间为什么以前没有玻璃

圆角矩形的法线只在边缘倾斜，窗口正中间是平的，所以折射只出现在圆角。`shader/center-lens.patch` 在平坦区域叠了一层浅穹顶，圆角大小不用再加大，中间也会弯。

## 别在插件加载时覆盖 so

2026-12-10 把新的 `libhyprliquid.so` 直接写进正在使用的文件，Hyprland 收到信号后退出，看门狗拉起了新会话，插件没有跟着起来，效果就没了。要换着色器时先卸再装：

```bash
hyprctl plugin unload /home/rugers/.local/lib/libhyprliquid.so
cp build/Release/libhyprliquid.so /home/rugers/.local/lib/libhyprliquid.so
hyprctl plugin load /home/rugers/.local/lib/libhyprliquid.so
```

## 切换

灵动岛栏右侧的「玻璃 / 原生」走 `scripts/glass-mode`。

```bash
glass-mode glass
glass-mode native
glass-mode status
```

过程记录在 `docs/liquid-glass.md`。
