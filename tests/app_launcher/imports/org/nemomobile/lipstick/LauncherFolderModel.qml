import QtQuick

// An empty launcher, enough for the grid to scroll
ListModel {
    property var blacklistedApplications: []
    property var allItems: []

    // What a drop of an icon asked for, as "createFolder INDEX" and "moveToFolder APP FOLDER"
    property var calls: []

    function createFolder(index, name) {
        calls.push("createFolder " + index)
        return { "title": name }
    }

    // get() of lipstick gives the folder itself, get() of this stub its row
    function moveToFolder(item, folder) {
        calls.push("moveToFolder " + item.title + " " + (folder.object ? folder.object.title : folder.title))
    }

    function indexOf(item) {
        return -1
    }
}
