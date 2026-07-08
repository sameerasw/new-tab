// background.js
// Handles contextMenus registration and relays the toggle-settings message to the newtab page.
// Used by both Chrome (MV3 service worker) and Firefox (MV2 background script).

const api = typeof browser !== "undefined" ? browser : chrome;

api.contextMenus.removeAll(() => {
  api.contextMenus.create({
    id: "open-settings",
    title: "Settings (Ctrl+,)",
    contexts: ["page"]
  });
});

api.contextMenus.onClicked.addListener((info, tab) => {
  if (info.menuItemId === "open-settings" && tab && tab.id) {
    api.tabs.sendMessage(tab.id, { action: "toggle-settings" });
  }
});
