import AppKit

func installEditMenuSoPasteShortcutWorks() {
    let editMenu = NSMenu(title: PanelCopy.EditMenu.title)
    editMenu.addItem(withTitle: PanelCopy.EditMenu.paste, action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    editMenu.addItem(withTitle: PanelCopy.EditMenu.selectAll, action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    let editMenuItem = NSMenuItem()
    editMenuItem.submenu = editMenu
    let mainMenu = NSMenu()
    mainMenu.addItem(editMenuItem)
    NSApp.mainMenu = mainMenu
}
