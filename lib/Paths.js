.pragma library

// Where a file:// address is on disk, for what wants a path.
function of(url) { return decodeURIComponent(String(url).replace("file://", "")) }
