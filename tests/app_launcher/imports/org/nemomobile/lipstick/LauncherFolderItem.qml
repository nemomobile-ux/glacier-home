import QtQuick

// A launcher folder: its rows have the app as "object" and, for the folder icon, the icon of the app as "iconId"
ListModel {
    property int type: LauncherModel.Folder
    property string title
    property int itemCount: count
    // The launcher, or the folder that has this folder
    property QtObject parentFolder: null
}
