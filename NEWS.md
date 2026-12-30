<!-- NEWS.md is maintained by https://fledge.cynkra.com, contributors should not edit this file -->

# roxygen2md 1.0.1.9042

## Features

### ci

- Delete a PR's head branch once the PR is closed (https://github.com/cynkra/cynkratemplate/issues/169).

  From https://github.com/cynkra/cynkratemplate/commit/70dc358d85e0353c36d4b9c1eb74d76a9bb1622f.

  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/7a341ef979fb752cd449ddf0f022ebfd2a4699fd

### ci

- Build the source tarball once per check run, check that file, and upload it (https://github.com/cynkra/cynkratemplate/issues/162).

  From https://github.com/cynkra/cynkratemplate/commit/68604c08be50ce55d9323a04535c58e20ce48e2f.

  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/03ae88fa7ed92d918c613166c01be5db3d22cd80

### ci

- Render the README by default, with `false` to opt out (https://github.com/cynkra/cynkratemplate/issues/153).

  From https://github.com/cynkra/cynkratemplate/commit/c2f5a4897aefe3c549aa0339dd8f2e6eb264c164.

  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/bfa3f64988d7c5089ddfd066cdbe46dd48b7bff3

## Chore

- Tidy DESCRIPTION with usethis::use_tidy_description().

  Claude-Session: https://claude.ai/code/session_01Hr1rd66LQMzkECnwuMqg3X

  Staged-in: https://github.com/krlmlr/roxygen2md/pull/15

## Continuous integration

- Accept snapshots even when the package masks base functions (https://github.com/cynkra/cynkratemplate/issues/174).

  From https://github.com/cynkra/cynkratemplate/commit/20697980d741596fe7d02d1baf9563dc96f85130.

  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/26ce47c73dbd4eac9bf683dc01cbc93c3efdcaa8

- Remove reverse dependencies recursively before checking (https://github.com/cynkra/cynkratemplate/issues/173).

  From https://github.com/cynkra/cynkratemplate/commit/a97b3a52619ab1f64149ec33eb4b11ec282526e5.

  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/5eadab8b8cceb8ac9d4640c13a9e41c537a1bfab

- Move the common actions to their latest major versions (https://github.com/cynkra/cynkratemplate/issues/171).

  From https://github.com/cynkra/cynkratemplate/commit/57432b7ee34e2950bae656e165b26b96236a200d.

  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/606193c8d7c56c45d2e6467d896d87ec3c08162c

- Call the shared tarball actions at `@main` (https://github.com/cynkra/cynkratemplate/issues/167).

  From https://github.com/cynkra/cynkratemplate/commit/c476eb732f3b9d2dc386cacff76aecd055c6ecef.

  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/f7f59a4706040332fe3b7e328f4a13c2b921f060

- Skip checks for documentation-only pull requests (https://github.com/cynkra/cynkratemplate/issues/101).

  From https://github.com/cynkra/cynkratemplate/commit/f9a6eea8eda08c44621cd2df1ebd90f5a69cd1c8.

  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/3d35eda93a5a30b0c0b016905b5446b4b20863a0

- Check pull requests against release branches (https://github.com/cynkra/cynkratemplate/issues/163).

  From https://github.com/cynkra/cynkratemplate/commit/f158c527768fd1218518def0d550c926d924eff4.

  Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01Hr1rd3asJu3Hf5g1358trq
  Staged-in: https://github.com/krlmlr/roxygen2md/commit/e0b565e4f4e2acda0e8a9f79fd22ae52a85735d0


# roxygen2md 1.0.1.9041

## Chore

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/46986777262


# roxygen2md 1.0.1.9040

## Chore

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/38032688028


# roxygen2md 1.0.1.9039

## Chore

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/36387626437


# roxygen2md 1.0.1.9038

## Continuous integration

- Run coverage checks after pkgdown push.

## Uncategorized

- Feat(ci): Render `README.md` and `index.md` in CI (cynkra/cynkratemplate#118).


# roxygen2md 1.0.1.9037

## Documentation

- Break lines at meaning boundaries (#62).

- Drop the branch from the coverage badge (#65).

- Harmonize README and pkgdown front page rendering (#59).

## Uncategorized

- Refactor(ci): Serve the revdep scripts with the actions instead of copying them (cynkra/cynkratemplate#149).

- Feat(ci): Run R-hub checks on every `cran-*` push, through `rhub-setup` and `rhub-check` actions (cynkra/cynkratemplate#145).

- Feat(ci): Report coverage on pull requests from this repository (cynkra/cynkratemplate#146).

- Ci: Bound every job with `timeout-minutes` (cynkra/cynkratemplate#144).

- Fix(revdep2): Let a slice with no packages check nothing instead of failing (cynkra/cynkratemplate#150).

- Feat: Build a binary package in every check job and share it as an artifact (cynkra/cynkratemplate#141).

- Fix(ci): Collect the fleet's workflow fixes after the move to central actions (cynkra/cynkratemplate#139).


# roxygen2md 1.0.1.9036

## Documentation

- Add "Supported By Posit" badge to roxygen2md website (@jeroenjanssens, #50).


# roxygen2md 1.0.1.9035

## Chore

- Remove Copilot setup steps.

## Uncategorized

- Refactor(ci): Serve the actions from this repository instead of copying them (cynkra/cynkratemplate#121).

- Refactor(ci): Move every script out of the workflows and into a named action (cynkra/cynkratemplate#120).

- Refactor(ci): Make an action of what the workflows say more than once.

- Refactor(ci): Move every script that could change out of the workflows.

- Refactor(ci): Extract the last three scripts, which only a named action can hold.

- Fix(ci): Keep the raw name expression out of the running job's step list (cynkra/cynkratemplate#119).

- Fix(fledge): Push the bump to the default branch wherever that is allowed (cynkra/cynkratemplate#117).

- Fix(ci): Make a failing `rcc` run say what failed, and link to it (cynkra/cynkratemplate#115).

- Fix(ci): Exempt deprecation warnings from the roxygenize warning gate (cynkra/cynkratemplate#114).


# roxygen2md 1.0.1.9034

## Features

### ci

- Align the `revdep2`, `revdep4` and `revdepx` subsystems with `rigraph`.

## Continuous integration

- Survive an archived CRAN package, cache revdep compiles (@krlmlr, #58).

## Uncategorized

- Ci: Fail the roxygenize step on roxygen2 warnings (#111).


# roxygen2md 1.0.1.9033

## Bug fixes

### ci

- Backport kit fixes from `rigraph`, `duckdb-r` and `dm`.


# roxygen2md 1.0.1.9032

## Continuous integration

- Wrap the commit status update into an action.

- Route ccache through one-word compiler wrappers on Unix.

- Name every step and restore the log entry `setup-pandoc` swallows.


# roxygen2md 1.0.1.9031

## Continuous integration

- Add sharded `revdep2` workflow.

## Uncategorized

- Ci: Harden `workflow_run` workflows against untrusted pull requests (#106).

- Ci: Pin third-party actions to commits and let Renovate keep them pinned (#105).


# roxygen2md 1.0.1.9030

## Chore

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/30974770859

## Continuous integration

- Remove unused pr-commands workflow.

## Uncategorized

- Ci: Give every workflow and job an explicit `permissions` block (#103).

- Ci: Pass workflow context through the environment, not into script text (#102).

- Ci: Add a Windows arm64 (`windows-11-arm`) check on R-release (#99).


# roxygen2md 1.0.1.9029

- Ci: Run all smoke-test checks even when one fails (#97).

- Ci: Apply matrix `env` vars in the workflow, not in custom actions (#95).

- Ci: Link the responsible workflow run in snapshot update PRs (#96).


# roxygen2md 1.0.1.9028

## Continuous integration

- Lock down `format-suggest` egress (audit → block).


# roxygen2md 1.0.1.9027

## Bug fixes

### ci

- Emit empty package matrix when there are no (rev)deps.

## Uncategorized

- Ci: Harden `format-suggest` against `pull_request_target` pwn requests (#93).


# roxygen2md 1.0.1.9026

## Continuous integration

- Run on Ubuntu 26.04.

- Align workflows with template.


# roxygen2md 1.0.1.9025

## Continuous integration

- Update ccache-action reference.

- Bump action version.


# roxygen2md 1.0.1.9024

- Ci: Unify fledge.yaml across cynkratemplate and fledge (#86).


# roxygen2md 1.0.1.9023

## Chore

- Add ccache to `.gitignore` and `.Rbuildignore`.

## Continuous integration

- Create snapshot update PR against correct branch.

- Add reference to `/apply-patch` workflow in commit message.

- Clarify rationale for not deploying on schedule.


# roxygen2md 1.0.1.9022

## Continuous integration

- Only run fledge on pushes to main.


# roxygen2md 1.0.1.9021

## Continuous integration

- Tweak fledge workflow and ccache action.


# roxygen2md 1.0.1.9020

## Continuous integration

- Cosmetics.

- Bump action versions.

- Install clang-format-21.

- Align fledge workflow.

- Harmonize.


# roxygen2md 1.0.1.9019

## Chore

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/25270173379


# roxygen2md 1.0.1.9018

## Chore

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/22790999033


# roxygen2md 1.0.1.9017

## Continuous integration

- Fix comment (#57).

- Tweaks (#56).

- Test all R versions on branches that start with cran- (#55).


# roxygen2md 1.0.1.9016

## Continuous integration

- Install binaries from r-universe for dev workflow (#54).


# roxygen2md 1.0.1.9015

## Continuous integration

- Fix reviewdog and add commenting workflow (#53).


# roxygen2md 1.0.1.9014

## Chore

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/17451400696

- Auto-update from GitHub Actions.

  Run: https://github.com/r-lib/roxygen2md/actions/runs/14636195570

## Continuous integration

- Use workflows for fledge (#52).

- Sync (#51).

- Use reviewdog for external PRs (#49).

- Cleanup and fix macOS (#48).

- Format with air, check detritus, better handling of `extra-packages` (#47).

- Enhance permissions for workflow (#45).

- Permissions, better tests for missing suggests, lints (#44).

- Only fail covr builds if token is given (#43).

- Always use `_R_CHECK_FORCE_SUGGESTS_=false` (#42).

- Correct installation of xml2 (#41).

- Explain (#40).

- Add xml2 for covr, print testthat results (#39).

- Fix (#38).

- Sync (#37).


# roxygen2md 1.0.1.9013

## Continuous integration

- Avoid failure in fledge workflow if no changes (#36).


# roxygen2md 1.0.1.9012

## Continuous integration

- Fetch tags for fledge workflow to avoid unnecessary NEWS entries (#35).


# roxygen2md 1.0.1.9011

## Continuous integration

- Use larger retry count for lock-threads workflow (#34).


# roxygen2md 1.0.1.9010

## Continuous integration

- Ignore errors when removing pkg-config on macOS (#33).


# roxygen2md 1.0.1.9009

## Continuous integration

- Explicit permissions (#32).


# roxygen2md 1.0.1.9008

## Continuous integration

- Use styler from main branch (#31).


# roxygen2md 1.0.1.9007

## Continuous integration

- Need to install R on Ubuntu 24.04 (#30).

- Use Ubuntu 24.04 and styler PR (#28).

## Uncategorized

- PLACEHOLDER https://github.com/r-lib/roxygen2md/pull/16 (#16).


# roxygen2md 1.0.1.9006

## Continuous integration

  - Correctly detect branch protection (#27).


# roxygen2md 1.0.1.9005

## Continuous integration

  - Use stable pak (#26).


# roxygen2md 1.0.1.9004

## Continuous integration

  - Trigger run (#25).
    
      - ci: Trigger run
    
      - ci: Latest changes


# roxygen2md 1.0.1.9003

## Continuous integration

  - Use pkgdown branch (#24).
    
      - ci: Use pkgdown branch
    
      - ci: Updates from duckdb
    
      - ci: Trigger run


# roxygen2md 1.0.1.9002

## Continuous integration

  - Install via R CMD INSTALL ., not pak (#23).
    
      - ci: Install via R CMD INSTALL ., not pak
    
      - ci: Bump version of upload-artifact action


# roxygen2md 1.0.1.9001

## Chore

  - Auto-update from GitHub Actions.
    
    Run: https://github.com/r-lib/roxygen2md/actions/runs/10425485750

  - Auto-update from GitHub Actions.
    
    Run: https://github.com/r-lib/roxygen2md/actions/runs/10208520603

  - Auto-update from GitHub Actions.
    
    Run: https://github.com/r-lib/roxygen2md/actions/runs/9728439771

  - Auto-update from GitHub Actions.
    
    Run: https://github.com/r-lib/roxygen2md/actions/runs/9691616200

## Continuous integration

  - Install local package for pkgdown builds.

  - Improve support for protected branches with fledge.

  - Improve support for protected branches, without fledge.

  - Sync with latest developments.

  - Use v2 instead of master.

  - Inline action.

  - Use dev roxygen2 and decor.

  - Fix on Windows, tweak lock workflow.

  - Avoid checking bashisms on Windows.

  - Better commit message.

  - Bump versions, better default, consume custom matrix.

  - Recent updates.


# roxygen2md 1.0.1.9000

- Merge branch 'cran-1.0.1'.


# roxygen2md 1.0.1 (2024-02-18)

## Bug fixes

- Refine regular expression for matching roxygen2 blocks.

## Features

- Prefer brio over enc (#16, #21).
- New `"indent"` scope for adding indent to `@param` and `@return` tags.

## Documentation

- Prefer pak.
- Update code of conduct.
- Use tidytemplate.
- Package documentation.
- Fix URLs.

## Testing

- Use testthat edition 3.

## Uncategorized

- Internal changes only.
- Harmonize yaml formatting.
- Revert changes to matrix section.
- Reduce parallelism.
- Also check dev on cran-\* branches.
- Update hash key for dev.
- Remove R 3.3.
- Merge pull request #15 from r-lib/b-gha.
- New `scope = "unlink"` to help hunt down unwanted `\link{...}` elements.
- Same as previous version.


# roxygen2md 1.0.0 (2019-06-17)

Initial release.

- Function `roxygen2md()` that can be run in the package's directory and converts all roxygen2 comments to Markdown, guiding the user with helpful output.
    - The `DESCRIPTION` is edited if necessary, or a message is given that the user should edit themselves.
    - Runs `document()` automatically if `markdown = TRUE` in `DESCRIPTION`.
    - Perform only partial conversion by specifying the `scope` argument.
    - Makes use of `usethis::proj_get()`.
- Function `find_rd()` to find the remaining Rd syntax
- Function `markdownify()` converts Rd to Markdown in character vectors (#10, @alexpghayes).
- RStudio add-in with menu items "Rd to Markdown" and "Find Rd.
