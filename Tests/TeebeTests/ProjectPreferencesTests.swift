import Foundation
import Testing
import TeebeCore
@testable import Teebe

@MainActor
@Suite("Global defaults and project overrides")
struct ProjectPreferencesTests {
    @Test func fieldOverridesSurviveDefaultChangesAndReset() {
        let prefs = PreferencesModel(state: AppState(showIgnored: true))
        prefs.repositoryPath = "/a"
        prefs.set(\.showIgnored, false)
        prefs.defaults.fileSort = "recent"
        #expect(prefs.effective.showIgnored == false)
        #expect(prefs.effective.fileSort == "recent")
        prefs.repositoryPath = "/b"
        #expect(prefs.effective.showIgnored == true)
        #expect(prefs.effective.fileSort == "recent")
        prefs.repositoryPath = "/a"
        prefs.reset(.files)
        #expect(prefs.effective.showIgnored == true)
        #expect(!prefs.hasOverrides(.files))
    }

    @Test func switchingProjectsRestoresFilePreferencesWithoutChangingDefaults() async throws {
        let env = makeTestEnvironment()
        let app = AppModel(environment: env)
        await app.selector.selectRepo(Repository(path: "/a"))
        app.selector.worktree.showIgnored = true
        app.selector.worktree.sortOrder = .recent
        app.groupWorktreesByMergeStatus = true
        #expect(app.preferences.defaults.showIgnored == false)
        await app.selector.selectRepo(Repository(path: "/b"))
        #expect(!app.selector.worktree.showIgnored)
        #expect(app.selector.worktree.sortOrder == .name)
        #expect(!app.groupWorktreesByMergeStatus)
        let restored = AppModel(environment: env)
        await restored.selector.selectRepo(Repository(path: "/a"))
        #expect(restored.selector.worktree.showIgnored)
        #expect(restored.selector.worktree.sortOrder == .recent)
        #expect(restored.groupWorktreesByMergeStatus)
        restored.preferences.reset(.files)
        #expect(!restored.selector.worktree.showIgnored)
    }

    @Test func explicitNoComparisonOverridesDefaultAndLegacyMigrates() {
        var state = AppState(cleanupTargetByRepo: ["/a": "refs/heads/release"], worktreeParentByRepo: ["/a": "/work"])
        state.defaultPreferences = ProjectPreferences(comparisonRef: "refs/heads/dev")
        let prefs = PreferencesModel(state: state)
        prefs.repositoryPath = "/a"
        #expect(prefs.effective.comparisonRef == "refs/heads/release")
        #expect(prefs.effective.worktreeParent == "/work")
        prefs.setComparison(nil, for: "/a")
        #expect(prefs.effective.comparisonRef == "")
        prefs.remove("/a")
        #expect(prefs.effective.comparisonRef == "refs/heads/dev")
    }

    private func preferencesWithEveryOverride() -> PreferencesModel {
        var state = AppState()
        state.projectPreferences = ["/a": ProjectPreferences(
            groupByStatus: true, fetchAutomatically: false, worktreeSort: "recent",
            fileSort: "recent", showIgnored: true,
            comparisonRef: "refs/heads/release", worktreeParent: "/work")]
        let prefs = PreferencesModel(state: state)
        prefs.repositoryPath = "/a"
        return prefs
    }

    @Test func filesGlobalDefaultsResetOnlyFileSettings() {
        let prefs = preferencesWithEveryOverride()
        #expect(prefs.hasOverrides(.files))
        prefs.reset(.files)
        #expect(prefs.projects["/a"] == ProjectPreferences(
            groupByStatus: true, fetchAutomatically: false, worktreeSort: "recent",
            comparisonRef: "refs/heads/release", worktreeParent: "/work"))
        #expect(!prefs.hasOverrides(.files))
        #expect(prefs.hasOverrides(.worktrees))
    }

    @Test func worktreesGlobalDefaultsResetOnlyWorktreeListSettings() {
        let prefs = preferencesWithEveryOverride()
        #expect(prefs.hasOverrides(.worktrees))
        prefs.reset(.worktrees)
        #expect(prefs.projects["/a"] == ProjectPreferences(
            fileSort: "recent", showIgnored: true,
            comparisonRef: "refs/heads/release", worktreeParent: "/work"))
        #expect(!prefs.hasOverrides(.worktrees))
        #expect(prefs.hasOverrides(.files))
    }

    @Test func comparisonAndFolderAloneEnableNeitherMenuReset() {
        var state = AppState()
        state.projectPreferences = ["/a": ProjectPreferences(comparisonRef: "", worktreeParent: "/work")]
        let prefs = PreferencesModel(state: state)
        prefs.repositoryPath = "/a"
        #expect(!prefs.hasOverrides(.files))
        #expect(!prefs.hasOverrides(.worktrees))
    }

    @Test func resettingBothMenusLeavesNoEmptyOverrideEntry() {
        var state = AppState()
        state.projectPreferences = ["/a": ProjectPreferences(groupByStatus: true, showIgnored: true)]
        let prefs = PreferencesModel(state: state)
        prefs.repositoryPath = "/a"
        prefs.reset(.files)
        prefs.reset(.worktrees)
        #expect(prefs.projects["/a"] == nil)
    }

    @Test func comparisonAndFolderEachReturnToTheGlobalDefaultAlone() {
        let prefs = preferencesWithEveryOverride()
        prefs.defaults.comparisonRef = "refs/heads/dev"
        prefs.defaults.worktreeParent = "/global"
        #expect(prefs.overrides(\.comparisonRef))
        #expect(prefs.overrides(\.worktreeParent))

        prefs.useDefault(\.comparisonRef)
        #expect(prefs.effective.comparisonRef == "refs/heads/dev")
        #expect(!prefs.overrides(\.comparisonRef))
        #expect(prefs.projects["/a"] == ProjectPreferences(
            groupByStatus: true, fetchAutomatically: false, worktreeSort: "recent",
            fileSort: "recent", showIgnored: true, worktreeParent: "/work"))

        prefs.useDefault(\.worktreeParent)
        #expect(prefs.effective.worktreeParent == "/global")
        #expect(!prefs.overrides(\.worktreeParent))
        #expect(prefs.projects["/a"] == ProjectPreferences(
            groupByStatus: true, fetchAutomatically: false, worktreeSort: "recent",
            fileSort: "recent", showIgnored: true))
        #expect(prefs.hasOverrides(.files))
        #expect(prefs.hasOverrides(.worktrees))
    }

    @Test func explicitNoComparisonCountsAsAnOverride() {
        var state = AppState()
        state.projectPreferences = ["/a": ProjectPreferences(comparisonRef: "")]
        let prefs = PreferencesModel(state: state)
        prefs.repositoryPath = "/a"
        #expect(prefs.overrides(\.comparisonRef))
        #expect(!prefs.overrides(\.worktreeParent))
        prefs.useDefault(\.comparisonRef)
        #expect(prefs.projects["/a"] == nil)
    }

    @Test func openingUsesSystemThenGlobalTypeThenProjectOverride() throws {
        let opener = FakeFileOpener()
        let env = makeTestEnvironment(opener: opener, chooseApp: { _, _, _ in URL(fileURLWithPath: "/Project.app") })
        let model = OpenWithModel(environment: env, apps: [".md": "/Global.app"])
        model.repositoryPath = "/a"
        try model.open(URL(fileURLWithPath: "/a/picture.png"))
        #expect(opener.apps.last == .some(nil))
        let file = URL(fileURLWithPath: "/a/readme.md")
        try model.open(file)
        #expect(opener.apps.last??.path == "/Global.app")
        try model.chooseAndOpen(file)
        try model.open(file)
        #expect(opener.apps.last??.path == "/Project.app")
        #expect(model.apps[".md"] == "/Global.app")
        model.repositoryPath = "/b"
        try model.open(file)
        #expect(opener.apps.last??.path == "/Global.app")
    }

    @Test func terminalPathsAreLiteralArguments() {
        let path = "/tmp/project with spaces; echo test"
        #expect(TerminalChoice.cmux.arguments(at: path) == ["new-workspace", "--cwd", path, "--focus", "true"])
        #expect(TerminalChoice.terminal.arguments(at: path) == ["-a", "Terminal", path])
    }

    @Test func manualFetchFailureCanBeRetried() async {
        let git = FakeGitClient()
        git.worktreesResult = [Worktree(path: "/a", branch: "main", isPrimary: true)]
        let app = AppModel(environment: makeTestEnvironment(git: git))
        await app.selector.selectRepo(Repository(path: "/a"))
        git.fetchError = .executableNotFound
        await app.refreshRemotes(force: true)
        #expect(app.fetchError != nil)
        #expect(!app.isFetching)
        git.fetchError = nil
        await app.refreshRemotes(force: true)
        #expect(app.fetchError == nil)
    }
}
