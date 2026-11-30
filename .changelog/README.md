# Changelog fragments

`CHANGELOG.md` and the GitHub release notes are generated from the files in this
directory with [go-changelog](https://github.com/hashicorp/go-changelog). Add one
file per merge request, named after the MR number: `.changelog/<MR>.txt` (the
number in the MR URL, so `!123` becomes `123.txt`).

CI (`changelog_check`) fails the pipeline of a merge request without one, unless
it carries the label `skip-changelog` (or `dependencies`), comes from Renovate,
or only changes files no customer can notice: Markdown files, `docs/`,
`examples/`, `templates/`, `.gitlab-ci.yml`, `.gitlab/`, `.github/`, `.claude/`,
`.gitignore`, `.golangci.yml`, `mise.toml`, `versions.env`, Go test files,
Terraform test files (`*.tftest.hcl`) and `testdata/`. Those are skipped
automatically, with the file list in the job log. A merge request that only
corrects earlier fragments needs none of its own either (see "Correcting a
fragment").

## When is an entry needed

For anything a customer can notice: a new resource, data source or attribute, a
changed default, a changed plan or apply behaviour, a fixed bug, a security fix,
a deprecation, a breaking change, a schema description that now says something
new or corrects a wrong statement. Not for refactors, build or release tooling,
or dependency bumps with no visible effect; add the `skip-changelog` label for
those, with a line `No changelog: <why>` in the merge request description (the
label skips the check, the line says why, for the reviewer). Tests, the files
in `docs/`, `examples/` and `templates/`, and CI config need nothing: CI skips
the check when a merge request touches only those. A schema description lives
in the Go code, so a change to it is not a docs change.

### Changes behind a server-side flag

The provider has no feature flags of its own; the backend enables some features
per organization. A change that only enrolled organizations can reach gets no
entry while the flag is off for everyone else: add the `skip-changelog` label
and mark the attribute or resource as the README says (Contributing, "Features
behind a server-side flag"). When a merge request mixes the two, the fragment
covers only the part every customer sees.

The feature is announced once, when it becomes generally available, with a
single `feature` entry that describes it as it is then, not the renames and
fixes it went through behind the flag. The flag is turned on server-side, which
cuts no provider release, so the entry goes in the merge request that removes
the limited-availability marker from the provider, merged before the flag is
turned on for everyone; the entry says which provider version is needed
("requires provider vX.Y.Z or later").

Make the fragment part of the general-availability ticket so it is not
forgotten.

## Format

One or more fenced blocks, each tagged with a type. The fence must start at
column 0. The examples below are indented on purpose so that this README is not
parsed as an entry.

    ```release-note:feature
    You can now manage external load balancers with `crusoe_load_balancer`.
    ```

Write for a customer, in one or two sentences, outcome first: lead with what
the reader can now do, then the resource or attribute that does it, not the
other way around. Address the reader as "you", never "the customer" or "the
user"; present tense; resources, attributes and values in backticks. Not what
the team did, and not how it was implemented. The same text goes to
`CHANGELOG.md`, to the GitHub release notes and, with a product tag, to the
body of the Crusoe Updates entry, so it has to read well on the site.

A merge request with several changes uses several blocks in the same file:

    ```release-note:enhancement
    You can now set `source_port_ranges` and `destination_port_ranges` on `crusoe_vpc_firewall_rule`, as lists of single ports, port ranges or `*`.
    ```

    ```release-note:bug
    Your first plan after importing a `crusoe_kubernetes_node_pool` no longer forces a replacement.
    ```

## Types

| Type | Section in CHANGELOG.md | Use for |
|---|---|---|
| `breaking-change` | BREAKING CHANGES | Users must change configuration or state to keep working |
| `security` | SECURITY | Security fixes |
| `feature` | FEATURES | New resources, data sources or capabilities |
| `enhancement` | ENHANCEMENTS | New attributes, better plans, changed defaults |
| `bug` | BUG FIXES | Something that was wrong and is fixed |
| `deprecation` | DEPRECATIONS | Still works, will be removed later |
| `note` | NOTES | Anything else users should know |

The type also decides the version of the next release: a `breaking-change`
entry makes it a major, a `feature`, `enhancement` or `deprecation` entry a
minor, the others a patch. `prepare_release` takes the version from the
fragments merged since the last tag and has no version input, so choose the
type for what the change is, not for the release you expect. A release that
comes out with the wrong version has a fragment with the wrong type: correct
it ("Correcting a fragment" below) and run `prepare_release` again
(RELEASING.md, "The version comes from the fragments").

A `breaking-change` entry ships in a planned major release, and the merge
request description links the plan with a line `Breaking change plan:
<link>`, the ticket or page that names the release and how customers are
told; CI fails the fragment without it. Prefer the deprecation path when the
old attribute can keep working next to the new one for a release: a
`DeprecationMessage` that names the replacement and a `deprecation` entry
now, the removal in the next major. A breaking change behind a server-side
flag is not one yet ("Changes behind a server-side flag" above): the merge
request that removes the limited-availability marker carries the entry and
the plan line. The review bot flags a breaking change that has no entry
(`.crusoe-review/breaking-change.md`).

The sections written by hand up to 1.8.0 used NEW FEATURES and UPGRADE NOTES
for what is `feature` and `breaking-change` here.

## Correcting a fragment

A fragment that is already on `main` is corrected where it is: edit
`.changelog/<MR>.txt`, the file of the merge request that made the change, in
a new merge request. Add the fragment a merged change should have had the
same way, under that merge request's number. Such a merge request needs no
fragment of its own and no label: when a merge request changes nothing but
fragments (and files no customer can notice), `changelog_check` checks the
fragments it adds or changes and asks for nothing else. In any other merge
request, the earlier fragments it touches are checked next to its own.

If the release-prep merge request is already open, run `prepare_release`
again once the correction is merged ([`RELEASING.md`](../RELEASING.md)): the
section is rendered again from the fragments.

## Product tag and title for Crusoe Updates

Entries that may appear on [Crusoe Updates](https://docs.crusoe.ai/updates/)
also name the product they touch, with an HTML comment inside the block. The
comment is invisible in the rendered changelog and in the GitHub release notes.

    ```release-note:feature
    You can now manage external load balancers with `crusoe_load_balancer`.
    <!-- site: infrastructure-cloud/networking -->
    <!-- title: Manage external load balancers with the Terraform provider -->
    ```

The value is `<category>/<subcategory>` from the site's
[`changelogConfig.json`](https://gitlab.com/crusoeenergy/island/external/docs/-/blob/main/src/data/changelogConfig.json)
(`platforms.<category>.subcategories.<subcategory>`), for example
`infrastructure-cloud/networking`, `security/iam` or `general/api`. A change to
the provider itself that touches no product, such as its configuration or
authentication, is tagged `developer-tools/terraform`; that tag is never the
fallback for a product the list does not name. Such a product gets its
subcategory in the site's `changelogConfig.json` first (a one-line merge request
in the docs repo; the check reads the list from the docs repo's `main`, so the
fragment can use it as soon as that merge request is merged). There is no copy
of that list here: the check reads the file from the docs repo and prints the
valid values when a tag is wrong. If the file cannot be read, the check reports
the tag as not validated and passes; the docs side validates again.

`feature`, `security` and `breaking-change` entries must carry a tag, or opt
out explicitly when the change is not worth a site entry:

    ```release-note:feature
    You can now run the provider on Linux on IBM Z (`linux_s390x`).
    <!-- site: none -->
    ```

For the other types the tag is optional: add one when a bug fix or an
enhancement deserves a site entry. Leave it out, or write
`<!-- site: none -->`, and the entry goes only to `CHANGELOG.md` and the GitHub
release notes, not to Crusoe Updates.

An entry with a product tag also carries the title of its site entry, in a
second comment: `<!-- title: ... -->`. One line, at most 70 characters, no
trailing period, written like the titles on Crusoe Updates ("Manage external
load balancers with the Terraform provider"): say the outcome, name the
provider or Terraform when the product alone would not make it obvious, and do
not start with "Added" or "Fixed", the badge already says that. The check
requires it whenever there is a tag other than `none`. The text itself goes to
the site as the entry body; see "Format" above for how to write it.

`make changelog-tags` lists the valid product tags.

At release time the tag ends up in `release-manifest.json`
(`make release-manifest`), attached to the GitHub release, from which the docs
repo drafts a site entry for each tagged line and opens a merge request for the
docs team.

## Writing a fragment with Claude Code

    /changelog            # or: /changelog 123, when the branch has no merge request yet

The skill (`.claude/skills/changelog/SKILL.md`) reads this file, looks at the
branch's diff and merge request, and tells a change behind a server-side flag
(no fragment, `skip-changelog`) from one every customer sees. Before writing
anything it asks what the diff cannot answer: whether a bug fix or an
enhancement deserves a site entry, which product when two fit, which title.
Then it writes the text and the title in the site's voice. Before it saves
the fragment, it checks each claim in the text against the diff, as the review
bot does (`.crusoe-review/changelog-fragment.md`). Then it saves
`.changelog/<MR>.txt` and runs the check. Claude Code also runs it on its own
when a branch with a customer-visible change is about to become a merge
request. Read what it wrote before you push: the author owns the fragment.

## Checking a fragment locally

    make changelog-check FILE=.changelog/123.txt

## How it becomes a changelog

`make changelog` on the release-prep branch (see
[`RELEASING.md`](../RELEASING.md), "By hand") renders every fragment added
since the last release tag with `changelog.tmpl` and `note.tmpl` into a new
section at the top of `CHANGELOG.md`. The release then publishes that section
as the GitHub release notes.
