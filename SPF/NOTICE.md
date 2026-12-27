# Embedded walking engine

Based on [Shortest Path Forever v1.59.5](https://github.com/cjber/shortest-path-forever/tree/23351f059c5a6ed90fe5fe092bb488101dcf3439) by cjber (Cillian Berragan) and contributors. Copyright remains with the original authors. GPL-3.0-or-later per the upstream TOC. See ../LICENSE.

On 2026-12-28 JNav flattened the following source paths into SPF/, added Files.xml for load order, and replaced the shared terrain global with private addon data in Nav*.lua, Path.lua and PathGrid.lua. Data and engine algorithms are otherwise unchanged.

* Routing/PathCeiling.lua, PathGrid.lua, Path.lua, PathJobs.lua
* Data/RoadCells.lua and RoadEdges.lua
* Nav/Nav*.lua (maps 0, 1 and 2991)

Generated data headers identify upstream sources and build versions. The matching [tools and recipes](https://github.com/cjber/shortest-path-forever/tree/23351f059c5a6ed90fe5fe092bb488101dcf3439/tools) are in the upstream repository. No SPF interface, slash commands or saved variables are loaded.
