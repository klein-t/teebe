import Foundation
import Observation
import TeebeCore

/// Settings edits defaults. The main window edits only the selected project's
/// optional overrides, so later default changes still reach inheriting fields.
@MainActor
@Observable
final class PreferencesModel {
    var defaults: ProjectPreferences { didSet { if defaults != oldValue { onChange() } } }
    private(set) var projects: [String: ProjectPreferences]
    var repositoryPath: String?
    @ObservationIgnored var onChange: () -> Void = {}

    init(state: AppState) {
        defaults = state.defaultPreferences ?? ProjectPreferences(
            groupByStatus: state.showMergeStatus ?? false,
            fetchAutomatically: state.fetchAutomatically ?? true,
            worktreeSort: state.worktreeSortOrder ?? "folder", fileSort: "name",
            showIgnored: state.showIgnored)
        projects = state.projectPreferences ?? [:]
        if state.projectPreferences == nil {
            for (path, ref) in state.cleanupTargetByRepo ?? [:] {
                projects[path, default: ProjectPreferences()].comparisonRef = ref
            }
            for (path, folder) in state.worktreeParentByRepo ?? [:] {
                projects[path, default: ProjectPreferences()].worktreeParent = folder
            }
        }
    }

    var effective: ProjectPreferences { effective(for: repositoryPath) }
    func effective(for path: String?) -> ProjectPreferences {
        (path.flatMap { projects[$0] } ?? ProjectPreferences()).inheriting(defaults)
    }

    /// The main-window menus that each offer "Use Global Defaults" for the
    /// settings they show. The comparison branch and worktree folder are kept.
    enum Menu { case files, worktrees }

    func hasOverrides(_ menu: Menu) -> Bool {
        guard let project = repositoryPath.flatMap({ projects[$0] }) else { return false }
        return Self.clearing(menu, in: project) != project
    }

    func set<Value>(_ key: WritableKeyPath<ProjectPreferences, Value?>, _ value: Value) {
        guard let path = repositoryPath else {
            defaults[keyPath: key] = value
            return
        }
        var project = projects[path] ?? ProjectPreferences()
        project[keyPath: key] = value
        projects[path] = project
        onChange()
    }

    func setComparison(_ ref: String?, for path: String) {
        projects[path, default: ProjectPreferences()].comparisonRef = ref ?? ""
        onChange()
    }

    func setWorktreeParent(_ folder: String, for path: String) {
        projects[path, default: ProjectPreferences()].worktreeParent = folder
        onChange()
    }

    func reset(_ menu: Menu) {
        guard let path = repositoryPath, let project = projects[path] else { return }
        let cleared = Self.clearing(menu, in: project)
        projects[path] = cleared == ProjectPreferences() ? nil : cleared
        onChange()
    }

    private static func clearing(_ menu: Menu, in project: ProjectPreferences) -> ProjectPreferences {
        var project = project
        switch menu {
        case .files:
            project.fileSort = nil
            project.showIgnored = nil
        case .worktrees:
            project.groupByStatus = nil
            project.worktreeSort = nil
            project.fetchAutomatically = nil
        }
        return project
    }

    /// Whether the selected project sets `key` itself instead of inheriting it.
    func overrides<Value>(_ key: KeyPath<ProjectPreferences, Value?>) -> Bool {
        guard let project = repositoryPath.flatMap({ projects[$0] }) else { return false }
        return project[keyPath: key] != nil
    }

    /// Make the selected project inherit `key` from the global defaults again.
    func useDefault<Value>(_ key: WritableKeyPath<ProjectPreferences, Value?>) {
        guard let path = repositoryPath, var project = projects[path], project[keyPath: key] != nil else { return }
        project[keyPath: key] = nil
        projects[path] = project == ProjectPreferences() ? nil : project
        onChange()
    }

    func remove(_ path: String) {
        projects[path] = nil
        onChange()
    }
}
