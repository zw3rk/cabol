let hex_string value = Digestif.SHA256.(to_hex (digest_string value))

let hex_bytes value = Digestif.SHA256.(to_hex (digest_bytes value))
