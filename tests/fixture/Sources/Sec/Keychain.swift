func store(_ query: [String: Any]) { SecItemAdd(query as CFDictionary, nil) }
