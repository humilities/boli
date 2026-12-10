# 液态玻璃终端实验

日期：2026-12-10。合成器是 Hyprland 0.56.2（`efb50993780079460b0cbed1363e2166a2de1d9f`）。

目标是让终端像 ShojiWM 那样有一层液态玻璃：背后的画面被折射、边缘有高光，字仍然能读。

## 参考了什么

- [ShojiWM](https://github.com/bea4dev/ShojiWM) 把液态玻璃做在合成器里。流程是抓窗口背后的画面，做模糊，再用跳洪算法做出边缘的距离场，最后做折射和色差。这不是终端自己能画出来的。
- [hyprliquid](https://github.com/zaregototsukai/hyprliquid) 是 Hyprland 插件，效果有 liquid glass、acrylic、mica、aero。窗口规则可以单独打开。这是这次真正装上的东西。
- [Niri-glass](https://github.com/zaroutt/Niri-glass) 是 niri 的着色器补丁（基于 kwin-effects-glass），不能装进 Hyprland。它的参数用来定 kitty 上的手感：折射别太猛，打开 RGB 色差，边缘要有高光。

## 为什么没跟 hyprliquid 的 main

main（2026-11-10）已经按 Hyprland 0.57 改过，头文件是 `desktop/view/window/Window.hpp`。这台机器的 0.56.2 头文件还在 `desktop/view/Window.hpp`，对不上，编不过。

用的是 0.57 适配之前的最后一次提交 `4bbb702`（2026-09-30，插件版本 0.2.1）。它对着本机的 `hyprland-devel-0.56.2` 编过，并且已经 `hyprctl plugin load` 成功。

源码在 `~/src/hyprliquid`，当前就是这个 detached 提交。产物：

```
~/.local/lib/libhyprliquid.so
```

没有装到 `/usr`，所以不需要 root。Hyprland 升级之后这个 so 会失效，必须对着新的头文件重编。0.57 及以后可以直接用上游 main。

重编：

```bash
cd ~/src/hyprliquid
git checkout 4bbb702
rm -rf build
cmake -B build/Release -DCMAKE_BUILD_TYPE=Release -DNO_SYSTEMD=ON
cmake --build build/Release -j
cp -f build/Release/libhyprliquid.so ~/.local/lib/libhyprliquid.so
hyprctl plugin load ~/.local/lib/libhyprliquid.so
```

`NO_SYSTEMD=ON` 只是关掉对 libsystemd 的依赖。跟系统配色走的 acrylic/mica 会退回浅色。kitty 这条规则不用那个功能。

## 现在生效的效果

只给 class 为 `kitty` 的窗口开 `liquid_glass`。一个圆角矩形不需要 VDF 贴图，所以 `vdf_map_mode` 是 0。`no_blur` 打开，避免 Hyprland 自己的 kawase 模糊和插件的折射叠在一起。

第一版太透，而且液态感只在 20px 的圆角边上。插件把透镜深度限制在窗口圆角以内，所以圆角不大时，中间几乎是一块普通透明。2026-12-10 又调了一版，让玻璃铺住终端的大部分：

| 项 | 第一版 | 现在 | 原因 |
| --- | --- | --- | --- |
| rounding_lua | 20 | 64 | 140 太圆，96 仍偏圆，收到 64 |
| glass_thickness | 180 | 220 | 760 加上色差会把背后的字拆成重影。220 只留一点透镜 |
| tint | 暖白 0.28 | 暖白 0.40 | 薄雾，背后的字还能读 |
| highlight_style | 3 | 3 | 边缘高光，不再加 RGB 色差 |
| glass_dispersion | 开 | 关 | 截图里边缘的青/品红重影就是这个 |
| kitty background_opacity | 0.5，失焦更透 | 0.22，失焦不再更透 | 平坦的 kitty 底色会挡住着色器；不透明度改由玻璃 tint 来做 |

参数和 Niri-glass 的对应：

| Niri-glass | hyprliquid | 现在的值 | 作用 |
| --- | --- | --- | --- |
| refraction-strength / power-factor | glass_thickness | 220 | 轻微透镜。太大时背后的字会错位 |
| fringing | glass_dispersion | 关 | 边缘不再拆成青/品红两层 |
| edge-lighting | highlight_style | 3 | 白色边缘高光 |
| saturation / vibrancy / adaptive-dim | tint_color + brightness | `rgba(0xff, 0xf8, 0xf7, 0.40)`，亮度 1.02 | 轻雾，背后文字还能读 |

kitty 的 `background_blur` 仍然是 0。已经开着的 kitty 要关掉重开，才会吃到新的透明度。圆角和折射在 `hyprctl reload` 之后就会作用到现有窗口。

启动时加载插件写在 `~/.config/hypr/hyprland.lua` 末尾的 `hyprland.start` 里。这次会话是手动 load 的，所以不用注销。

Super+Return 仍然开 kitty。Super+Shift+Return 仍指向之前那个客户端试验 `glass-term`。

## 中间的透镜

圆角矩形的折射只发生在边缘。`shader/center-lens.patch` 在法线几乎垂直的区域叠了一层浅穹顶，所以窗口中间也会弯，圆角不用再加大。

2026-12-10 15:43 把编好的 so 直接覆盖正在加载的文件，Hyprland 崩溃并由看门狗重启。新会话里插件没加载，模式文件还停在 `native`，所以玻璃看起来消失了。恢复方式是重新 `plugin load`，再 `glass-mode glass`。换 so 之前要先 `plugin unload`。

## 原生终端和液态玻璃怎么换

原来的终端还在。改玻璃之前的 kitty 是透明度 0.65、自己的 `background_blur 32`、没有液态着色器。备份是 `~/.config/kitty/kitty.conf.bak-20261210-before-hyprliquid`。

切换按钮挂在灵动岛这一条栏的右侧，和托盘、控制中心放在一起，显示「玻璃」或「原生」。灵动岛胶囊内部的图标是写死的（媒体、时钟、天气、通知），插件加不进去，所以没有塞进胶囊正中间。

原来屏幕右上角那颗单独的按钮已经撤掉。

按钮跑的是 `~/.local/bin/glass-mode`。它改 `~/.config/hypr/glass-choice.lua` 和 `~/.config/kitty/glass-mode.conf`，然后 `hyprctl reload`，并向正在运行的 kitty 发 `SIGUSR1` 让它们重读配置。

- **液态玻璃**：圆角 64，折射 220，没有 RGB 色差，薄一层暖白，背后的字应该还能读。
- **原生终端**：关掉液态着色器，回到原来的透明度和模糊。圆角是 `rounding_lua` 48（桌面默认是 12），比之前的 20 更圆。液态玻璃的圆角和折射不动。

2026-12-10 16:40 液态玻璃按 class `kitty` 铺到每一个终端，不按某个程序单独开。规则对齐 [hyprliquid](https://github.com/zaregototsukai/hyprliquid) 的 kitty 示例：`liquid_glass`、色散打开、圆角 64、高光样式 2。折射走插件挂上的模糊采样，所以 `no_blur` 关掉，背后先被取走再弯，这是 [ShojiWM](https://github.com/bea4dev/ShojiWM) 的顺序。色散用 1.01 / 1.045 / 1.08，接近 [Niri-glass](https://github.com/zaroutt/Niri-glass) 默认 fringing 0.3。厚度 640，暗色薄雾 0.35，kitty 背景全透。程序自己画的不透明底色仍会盖住那一块像素。

```bash
glass-mode glass
glass-mode native
glass-mode status
```

## 客户端试验为什么停了

`~/.local/bin/glass-term` 是 GTK3 + VTE 的透明终端，自己画边缘高光和色边，背后交给 Hyprland 模糊。截图里能看到磨砂和圆角，但 VTE 的字形没有进到画面上（cairo 画的测试字可以）。Wayland 上客户端也拿不到窗口背后的像素，做不出 ShojiWM 那种折射。所以这条路留着，不再当正式终端。

## 备份

改之前复制的原件：

| 文件 | 备份 |
| --- | --- |
| `~/.config/hypr/hyprland.lua`（改玻璃之前的原配置） | `hyprland.lua.bak-20261210-before-glass` |
| `~/.config/hypr/hyprland.lua`（加上模糊、还没装插件时） | `hyprland.lua.bak-20261210-before-hyprliquid` |
| `~/.config/hypr/dms/binds-user.lua` | `binds-user.lua.bak-20261210-before-glass` |
| `~/.config/kitty/kitty.conf` | `kitty.conf.bak-20261210-before-hyprliquid` |
| `~/.config/hypr/hyprland.lua`（加强玻璃之前） | `hyprland.lua.bak-20261210-before-stronger-glass` |
| `~/.config/kitty/kitty.conf`（加强玻璃之前） | `kitty.conf.bak-20261210-before-stronger-glass` |
| 本文（加强玻璃之前） | `liquid-glass.md.bak-20261210-before-stronger-glass` |
| `~/.config/hypr/hyprland.lua`（收圆角、减糊、加折射之前） | `hyprland.lua.bak-20261210-before-sharper-glass` |
| 本文（同一时刻） | `liquid-glass.md.bak-20261210-before-sharper-glass` |
| `~/.config/hypr/hyprland.lua`（加切换按钮之前） | `hyprland.lua.bak-20261210-before-toggle` |
| `~/.config/kitty/kitty.conf`（同一时刻） | `kitty.conf.bak-20261210-before-toggle` |
| 本文（同一时刻） | `liquid-glass.md.bak-20261210-before-toggle` |
| `~/.config/dms/settings.json`（按钮放上灵动岛栏之前） | `settings.json.bak-20261210-before-island-toggle` |
| `~/.config/hypr/hyprland.lua`（撤掉独立按钮之前） | `hyprland.lua.bak-20261210-before-island-toggle` |
| 本文（同一时刻） | `liquid-glass.md.bak-20261210-before-island-toggle` |

退回装插件之前，插件先卸掉，再覆盖配置：

```bash
hyprctl plugin unload /home/rugers/.local/lib/libhyprliquid.so
cp ~/.config/hypr/hyprland.lua.bak-20261210-before-hyprliquid ~/.config/hypr/hyprland.lua
cp ~/.config/kitty/kitty.conf.bak-20261210-before-hyprliquid ~/.config/kitty/kitty.conf
hyprctl reload
```

退回这次实验之前的 Hyprland 配置：

```bash
cp ~/.config/hypr/hyprland.lua.bak-20261210-before-glass ~/.config/hypr/hyprland.lua
cp ~/.config/hypr/dms/binds-user.lua.bak-20261210-before-glass ~/.config/hypr/dms/binds-user.lua
hyprctl reload
```

## 验证

2026-12-10 第一版浮在壁纸和浏览器上看过：圆角面板是磨砂的，字能读，但中间太透，液态弯边只在细圆角上。随后把圆角、折射和 tint 加大，让玻璃盖住终端的大部分。已经开着的 kitty 需要重开一次，透明度才会跟上。
