.pragma library

var defaultIcon = "/usr/share/glacier-home/qml/images/glacier.svg"

function iconAlias(icon) {

    // Sailfish OS theme names that services such as commhistoryd send, and the Glacier theme icons for them
    var aliases = {
        'icon-lock-missed-call' : 'phone-slash',
        'icon-lock-voicemail' : 'voicemail',
        'icon-system-battery' : 'battery',
        'icon-system-charging' : 'plug',
        'icon-system-usb' : 'usb',
        'icon-system-warning' : 'warning'
    }
    if (aliases[icon] !== undefined) {
        return aliases[icon];
    }
    return icon

}

// A file is a photo (for example the contact that sent an SMS), a theme name is an icon
function isPhoto(image, appIcon) {
    if (!image || image === appIcon) {
        return false
    }
    return image.indexOf("/") === 0 || image.indexOf("file://") === 0
}

// The Sailfish OS names that commhistoryd sends as app icons, for which a Glacier app has its own icon
var appIcons = {
    'icon-lock-sms' : '/usr/share/glacier-messages/glacier-messages.png'
}

function notificationImage(icon, appIcon) {
    if (appIcons[icon] !== undefined) {
        icon = appIcons[icon]
    }
    if (appIcons[appIcon] !== undefined) {
        appIcon = appIcons[appIcon]
    }
    if (icon) {
        if(icon.indexOf("/") === 0) {
            return "file://" + icon
        } else if (icon.indexOf("://") > 0) {
            return icon
        } else {
            return "image://theme/" + iconAlias(icon)
        }
    } else if (appIcon) {
        if(appIcon.indexOf("/") === 0) {
            return "file://" + appIcon
        } else {
            return "image://theme/" + iconAlias(appIcon)
        }
    } else {
        return defaultIcon
    }

}
