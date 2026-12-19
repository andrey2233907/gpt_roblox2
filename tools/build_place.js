#!/usr/bin/env node
/*
 * build_place.js — собирает готовый файл места BananaFactoryTycoon.rbxlx
 * из Lua-исходников в src/. Результат открывается в Roblox Studio
 * двойным кликом, без Rojo и без ручного создания структуры.
 *
 * Запуск:  node tools/build_place.js
 */
const fs = require("fs");
const path = require("path");

const ROOT = path.resolve(__dirname, "..");
const OUT = path.join(ROOT, "BananaFactoryTycoon.rbxlx");

let refCounter = 0;
function nextRef() {
  return String(refCounter++);
}

function readSource(rel) {
  const src = fs.readFileSync(path.join(ROOT, rel), "utf8");
  if (src.includes("]]>")) {
    throw new Error("Источник содержит ']]>' и требует экранирования CDATA: " + rel);
  }
  return src;
}

// Имя и класс скрипта по имени файла (как в Rojo):
//   Name.server.lua -> Script, Name.client.lua -> LocalScript, Name.lua -> ModuleScript
function scriptNode(rel) {
  const base = path.basename(rel);
  let cls, name;
  if (base.endsWith(".server.lua")) {
    cls = "Script";
    name = base.slice(0, -".server.lua".length);
  } else if (base.endsWith(".client.lua")) {
    cls = "LocalScript";
    name = base.slice(0, -".client.lua".length);
  } else if (base.endsWith(".lua")) {
    cls = "ModuleScript";
    name = base.slice(0, -".lua".length);
  } else {
    throw new Error("Неизвестное расширение файла: " + rel);
  }
  return { class: cls, name, source: readSource(rel) };
}

function folder(name, children) {
  return { class: "Folder", name, children };
}

function remote(name) {
  return { class: "RemoteEvent", name };
}

// =====================================================================
// Дерево места
// =====================================================================
const tree = [
  {
    class: "Workspace",
    name: "Workspace",
    children: [{ class: "Terrain", name: "Terrain" }],
  },
  {
    class: "ReplicatedStorage",
    name: "ReplicatedStorage",
    children: [
      folder("Config", [
        scriptNode("src/ReplicatedStorage/Config/GameConfig.lua"),
        scriptNode("src/ReplicatedStorage/Config/NumberFormat.lua"),
      ]),
      folder("Remotes", [remote("Action"), remote("State"), remote("Notify")]),
    ],
  },
  {
    class: "ServerScriptService",
    name: "ServerScriptService",
    children: [
      folder("Server", [
        scriptNode("src/ServerScriptService/Server/ServerMain.server.lua"),
        folder("Modules", [
          scriptNode("src/ServerScriptService/Server/Modules/Models.lua"),
          scriptNode("src/ServerScriptService/Server/Modules/Economy.lua"),
          scriptNode("src/ServerScriptService/Server/Modules/PlotBuilder.lua"),
          scriptNode("src/ServerScriptService/Server/Modules/DataManager.lua"),
          scriptNode("src/ServerScriptService/Server/Modules/Admin.lua"),
          scriptNode("src/ServerScriptService/Server/Modules/Products.lua"),
        ]),
      ]),
    ],
  },
  {
    class: "StarterPlayer",
    name: "StarterPlayer",
    children: [
      {
        class: "StarterPlayerScripts",
        name: "StarterPlayerScripts",
        children: [
          folder("Client", [
            scriptNode("src/StarterPlayer/StarterPlayerScripts/ClientMain.client.lua"),
            scriptNode("src/StarterPlayer/StarterPlayerScripts/Panels.lua"),
            scriptNode("src/StarterPlayer/StarterPlayerScripts/UiLib.lua"),
          ]),
        ],
      },
    ],
  },
];

// =====================================================================
// Сериализация в XML (rbxlx)
// =====================================================================
function escapeXml(s) {
  return s
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;");
}

function emit(node, indent) {
  const pad = "\t".repeat(indent);
  let s = `${pad}<Item class="${node.class}" referent="${nextRef()}">\n`;
  s += `${pad}\t<Properties>\n`;
  s += `${pad}\t\t<string name="Name">${escapeXml(node.name)}</string>\n`;
  if (node.source !== undefined) {
    s += `${pad}\t\t<ProtectedString name="Source"><![CDATA[${node.source}]]></ProtectedString>\n`;
  }
  s += `${pad}\t</Properties>\n`;
  for (const child of node.children || []) {
    s += emit(child, indent + 1);
  }
  s += `${pad}</Item>\n`;
  return s;
}

let xml =
  '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n';
xml += '\t<Meta name="ExplicitAutoJoints">true</Meta>\n';
xml += "\t<External>null</External>\n";
xml += "\t<External>nil</External>\n";
for (const node of tree) {
  xml += emit(node, 1);
}
xml += "</roblox>\n";

fs.writeFileSync(OUT, xml, "utf8");
const kb = (fs.statSync(OUT).size / 1024).toFixed(1);
console.log(`OK: ${path.relative(ROOT, OUT)} (${kb} KB)`);
