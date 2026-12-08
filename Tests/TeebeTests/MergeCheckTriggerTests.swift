import Foundation
import Testing
import TeebeCore
@testable import Teebe

/// The worktree list reruns the merge check when `mergeTargetRevision` moves, so
/// counting its bumps counts the merge checks a preference change asks for. The
/// check reads only the selected repository and its extra merge target.
@MainActor
@Suite("Only merge settings rerun the merge check")
struct MergeCheckTriggerTests {
    @Test("preferences the merge check does not read leave it alone")
    func unrelatedPreferencesDoNotRecheck() async {
        let app = AppModel(environment: makeTestEnvironment())
        await app.selector.selectRepo(Repository(path: "/a"))
        let revision = app.mergeTargetRevision

        app.selector.worktree.showIgnored = true
        app.selector.worktree.sortOrder = .recent
        app.groupWorktreesByMergeStatus = true
        app.worktreeSortOrder = .status
        app.fetchAutomatically = false
        app.preferences.setWorktreeParent("/work", for: "/a")
        app.preferences.defaults.fileSort = "recent"
        app.preferences.defaults.showIgnored = true

        #expect(app.mergeTargetRevision == revision)
    }

    @Test("changing the selected project's comparison branch reruns the check once per change")
    func comparisonChangeRechecks() async {
        let app = AppModel(environment: makeTestEnvironment())
        await app.selector.selectRepo(Repository(path: "/a"))
        let revision = app.mergeTargetRevision

        app.setExtraMergeTarget("refs/heads/dev", for: "/a")
        #expect(app.mergeTargetRevision == revision + 1)
        // Saving the same branch again cannot change the result.
        app.setExtraMergeTarget("refs/heads/dev", for: "/a")
        #expect(app.mergeTargetRevision == revision + 1)
        app.setExtraMergeTarget(nil, for: "/a")
        #expect(app.mergeTargetRevision == revision + 2)
    }

    @Test("a global comparison branch the selected project inherits reruns the check")
    func inheritedComparisonChangeRechecks() async {
        let app = AppModel(environment: makeTestEnvironment())
        await app.selector.selectRepo(Repository(path: "/a"))
        let revision = app.mergeTargetRevision

        app.preferences.defaults.comparisonRef = "refs/heads/release"
        #expect(app.mergeTargetRevision == revision + 1)

        // A project that overrides it is not affected by the default.
        app.setExtraMergeTarget("refs/heads/dev", for: "/a")
        let overridden = app.mergeTargetRevision
        app.preferences.defaults.comparisonRef = "refs/heads/main"
        #expect(app.mergeTargetRevision == overridden)
    }

    @Test("another project's comparison branch does not recheck the one on screen")
    func otherProjectComparisonDoesNotRecheck() async {
        let app = AppModel(environment: makeTestEnvironment())
        await app.selector.selectRepo(Repository(path: "/a"))
        let revision = app.mergeTargetRevision

        app.setExtraMergeTarget("refs/heads/dev", for: "/b")
        #expect(app.mergeTargetRevision == revision)
    }

    @Test("after switching projects, the new project's comparison change still reruns the check")
    func comparisonChangeAfterSwitchRechecks() async {
        let app = AppModel(environment: makeTestEnvironment())
        await app.selector.selectRepo(Repository(path: "/a"))
        app.setExtraMergeTarget("refs/heads/dev", for: "/a")
        await app.selector.selectRepo(Repository(path: "/b"))
        let revision = app.mergeTargetRevision

        // The same branch as the previous project's, but new for this one.
        app.setExtraMergeTarget("refs/heads/dev", for: "/b")
        #expect(app.mergeTargetRevision == revision + 1)
    }

    @Test("returning the comparison branch to the global default reruns the check only if the branch changes")
    func comparisonDefaultRechecksOnlyOnChange() async {
        let app = AppModel(environment: makeTestEnvironment())
        await app.selector.selectRepo(Repository(path: "/a"))
        app.preferences.defaults.comparisonRef = "refs/heads/release"
        app.setExtraMergeTarget("refs/heads/dev", for: "/a")
        let revision = app.mergeTargetRevision

        app.preferences.useDefault(\.comparisonRef)
        #expect(app.mergeTargetRevision == revision + 1)

        // An override naming the global branch already checks against it.
        app.setExtraMergeTarget("refs/heads/release", for: "/a")
        app.preferences.useDefault(\.comparisonRef)
        #expect(app.mergeTargetRevision == revision + 1)
        #expect(!app.preferences.overrides(\.comparisonRef))
    }
}
