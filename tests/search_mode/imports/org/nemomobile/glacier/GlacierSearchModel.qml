import QtQuick

// Every search gives the rows in SearchResults.rows
ListModel {
    function search(text) {
        clear()
        for (let i = 0; i < SearchResults.rows.length; i++) {
            append(SearchResults.rows[i])
        }
    }
}
