#!/bin/bash
# lupdate and the translators see only the text literal of qsTr() and tr(). A text built from pieces, as in
# qsTr("Open" + " " + name), is never found in the catalog: such a text needs qsTr("Open %1").arg(name).
# Usage: translatable-strings.sh SOURCE_DIR
SOURCE_DIR=$1
# A call is fine when its first argument is one literal followed by "," or ")"
PATTERN='\b(qsTr|tr)\((?!\s*"(?:[^"\\]|\\.)*"\s*[,)])'
if grep -rnP "$PATTERN" --include=*.qml --include=*.js --include=*.cpp --include=*.h \
        "$SOURCE_DIR/src" "$SOURCE_DIR/lib" "$SOURCE_DIR/settings-plugins"; then
    echo "FAIL: the calls above build their text from pieces"
    exit 1
fi
echo "PASS"
