import Darwin
import Foundation

enum PlannerStore {
    enum StoreError: LocalizedError {
        case sharedFolderUnavailable
        case lock(Int32)

        var errorDescription: String? {
            switch self {
            case .sharedFolderUnavailable:
                "Shared storage is unavailable. Check App Group signing in Xcode."
            case .lock(let code):
                "Could not lock the planner database (\(code))."
            }
        }
    }

    static func load() throws -> Planner {
        try access { file in try read(file) }
    }

    @discardableResult
    static func update(_ change: (inout Planner) -> Void) throws -> Planner {
        try access { file in
            var planner = try read(file)
            change(&planner)
            try JSONEncoder().encode(planner).write(to: file, options: .atomic)
            return planner
        }
    }

    private static func read(_ file: URL) throws -> Planner {
        do {
            return try JSONDecoder().decode(Planner.self, from: Data(contentsOf: file))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            let planner = Planner()
            try JSONEncoder().encode(planner).write(to: file, options: .atomic)
            return planner
        }
    }

    private static func access<T>(_ body: (URL) throws -> T) throws -> T {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "PlannerAppGroup") as? String,
              let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else {
            throw StoreError.sharedFolderUnavailable
        }
        let lockFile = folder.appending(path: "planner.lock")
        let descriptor = open(lockFile.path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else { throw StoreError.lock(errno) }
        defer { close(descriptor) }
        while flock(descriptor, LOCK_EX) != 0 {
            if errno != EINTR { throw StoreError.lock(errno) }
        }
        return try body(folder.appending(path: "planner.json"))
    }
}
