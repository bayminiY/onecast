# 鱼种和体重估算

静湖的原有六种鱼先抽物种，再抽长度，最后根据长度估算重量。表中的区间、常见尺寸和出现率用于游戏平衡，不代表野外调查中的完整范围。体重取整到克，下限为 1 克。L 以毫米计，C 为 L / 10，以厘米计。

| 鱼种 | 长度区间与常见值（毫米） | 基准体重（克） | 近 / 中 / 远权重 |
| --- | --- | --- | --- |
| 鲫鱼 | 105–269，165 | 0.00000765 × L^3.13 | 48 / 14 / 5 |
| 鲤鱼 | 172–620，300 | 0.00000883 × L^3.07 | 6 / 20 / 45 |
| 草鱼 | 334–860，428 | 0.00000519 × L^3.14 | 2 / 25 / 19 |
| 高体鳑鲏 | 43–66，51 | 0.01225 × C^3 | 38 / 9 / 0 |
| 鲶鱼 | 193–610，360 | 0.00840 × C^2.908 | 3 / 6 / 37 |
| 乌鳢 | 250–517，342 | 0.00650 × C^3.069 | 11 / 27 / 9 |

新鱼的体况在基准值的 91%–109% 之间随机变化。不同研究采用的水域、样本、鱼龄和测长方法有差别，部分长度需要外推。高体鳑鲏用肥满度近似换算。旧记录保留原有尺寸，放生后重逢可能会长大。

以竿柄到当前屏幕可用区域最远角落的距离为基准。落点距离小于 36% 为近处，36% 至不足 68% 为中段，其余为远处。这里只用距离模拟水深。

## 参数参考

- 鲫鱼、鲤鱼参考[博斯腾湖鱼类资源组成、体长与体重关系及生长状况](https://doi.org/10.14188/j.ajsh.2020.02.004)。
- 草鱼参考[Morrow 等人的草鱼研究](https://seafwa.org/sites/default/files/journal-articles/MORROW-187-194.pdf)。
- 高体鳑鲏参考[Rhodeus ocellatus 相关研究](https://www.maxapress.com/data/article/jai/preview/pdf/jai-0026-0002.pdf)。
- 鲶鱼参考[FishBase 的 Silurus asotus 长重关系](https://fishbase.se/popdyn/LWRelationshipList.php?GenusName=Silurus&ID=6566&SpeciesName=asotus&fc=132)。
- 乌鳢参考[FishBase 的 Channa argus 长重关系](https://fishbase.se/popdyn/LWRelationshipList.php?GenusName=Channa&ID=4799&SpeciesName=argus&fc=431)。

## v0.3.0 的新鱼种

下表的长度为游戏下限、常见值和上限，单位为毫米。公式中 L 为毫米，C 为厘米。不同来源的测长口径和样本有差异。少量参考点、区间外推和按体形设置的近似模型仅适用于游戏。

| 地点 | 鱼种 | 长度 | 基准克数 |
| --- | --- | --- | --- |
| 静湖 | 黄颡鱼 | 87 / 140 / 206 | 0.0001 × L^2.6121 |
| 静湖 | 鳜鱼 | 175 / 305 / 436 | 0.0112 × C^3.069 |
| 海礁 | 条石鲷 | 140 / 212 / 394 | 0.03503 × C^3 |
| 海礁 | 竹荚鱼 | 104 / 187 / 280 | 0.00950 × C^2.98 |
| 海礁 | 黑鲷 | 105 / 191 / 287 | 0.04 × C^2.95 |
| 海礁 | 真鲷 | 175 / 325 / 658 | 0.0191 × C^2.92 |
| 海礁 | 鲐鱼 | 153 / 245 / 395 | 0.0102 × C^3 |
| 海礁 | 花鲈 | 220 / 388 / 675 | 0.015 × C^3 |
| 海礁 | 褐菖鲉 | 116 / 185 / 323 | 0.0113 × C^3.13 |
| 海礁 | 日本鱚 | 110 / 164 / 235 | 0.0078 × C^3 |
| 海礁 | 牙鲆 | 191 / 328 / 520 | 0.00440 × C^3.243 |

黄颡鱼参考[锦江河干流黄颡鱼的年龄、生长和资源利用研究](https://www.shchkx.com/CN/abstract/abstract16098.shtml)。其他物种的参考条目有 [鳜鱼](https://nrm-fishbaselinux01.nrm.se/popdyn/LWRelationshipList.php?GenusName=Siniperca&ID=28054&SpeciesName=chuatsi&fc=667)、[条石鲷](https://www.fishbase.org/popdyn/LWRelationshipList.php?GenusName=Oplegnathus&ID=6532&SpeciesName=fasciatus&fc=347)、[竹荚鱼](https://www.fishbase.org/popdyn/LWRelationshipList.php?GenusName=Trachurus&ID=366&SpeciesName=japonicus&fc=314)、[黑鲷](https://fishbase.org/popdyn/LWRelationshipList.php?GenusName=Acanthopagrus&ID=6531&SpeciesName=schlegelii&fc=330)、[真鲷](https://fishbase.se/popdyn/LWRelationshipList.php?GenusName=Pagrus&ID=445&SpeciesName=major&fc=330)、[褐菖鲉](https://www.fishbase.net.br/popdyn/LWRelationshipList.php?GenusName=Sebastiscus&ID=4597&SpeciesName=marmoratus&fc=573)与[牙鲆](https://fishbase.se/popdyn/LWRelationshipList.php?ID=1351&fc=514&genusname=Paralichthys&speciesname=olivaceus)。鲐鱼、花鲈和日本鱚使用按体形估算的游戏系数。

v0.3.0 里的近、中、远权重在同一水域和稀有度内比较。基础概率约为常见 65%、少见 25%、稀有 7%、普通奇遇 3%。落点、连续重复、连续 20 尾未遇稀有鱼及图鉴剩余种类都会改变实际概率。详细数值见 Sources/Waters.swift。

## v0.4.0 山溪

山溪为虚构淡水场景，不同地区的溪流鱼种在游戏内共用一个钓点。新鱼的质量由厘米长度的三次方乘以按体型估算的游戏系数，再乘 0.91 到 1.09 的个体浮动。这些数值用于游戏平衡，未按野外采样做回归。

| 鱼种 | 游戏长度范围 | 系数 |
| --- | --- | --- |
| 马口鱼 | 8.5–22.4 cm | 0.0102 |
| 宽鳍鱲 | 6.5–16.3 cm | 0.011 |
| 大吻鰕虎 | 4–7.9 cm | 0.012 |
| 光唇鱼 | 8.8–23.9 cm | 0.0135 |
| 香鱼 | 11.2–26.1 cm | 0.0102 |
| 中华倒刺鲃 | 16.5–47.5 cm | 0.014 |
| 虹鳟 | 23.5–53.2 cm | 0.0115 |
| 溪鳟 | 14.5–39.5 cm | 0.011 |

参考 [台湾鱼类资料库的大吻鰕虎条目](https://fishdb.sinica.edu.tw/chi/species.php?id=381838)。鱼图为游戏风格化插画。
