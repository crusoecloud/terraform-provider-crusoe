---
name: changelog
description: Draft the changelog fragment of the current branch, .changelog/<MR>.txt, per .changelog/README.md - type, customer-facing text, product tag and site title - and validate it with make changelog-check. Use before opening a merge request with a customer-visible change, when the user asks for a fragment, a release note or a changelog entry, or when a fragment needs rewording. Tells a change behind a server-side flag from one every customer sees, and asks before deciding what the diff cannot answer.
argument-hint: [MR number] [what changed, when the diff does not say]
allowed-tools: Read, Grep, Glob, Bash, Write, Edit, AskUserQuestion
---

Draft or update the changelog fragment for the merge request of the current branch, and settle with the author what the diff cannot settle.

The user invoked this skill with: $ARGUMENTS

## Steps

1. **Read the rules first.** `.changelog/README.md` describes the format, the types, the product tag and the title. Follow it over anything you remember.

2. **Find the merge request number.** The file is `.changelog/<MR IID>.txt`. Use the number in `$ARGUMENTS` if there is one; otherwise run `glab mr view --output json 2>/dev/null | jq -r .iid` for the current branch. If there is no merge request yet, stop and ask the user to open it or to give you the number. The file name depends on it; never guess it.

3. **Understand the change.** Run `git fetch -q origin main`, then `git diff origin/main...HEAD --stat`, the diff of the non-test Go files (`git diff origin/main...HEAD -- '*.go' ':!*_test.go'`), the diff of the generated docs (`git diff origin/main...HEAD -- docs/`, which shows schema changes as the customer sees them), the commit messages, and `glab mr view` for the title and description. Then work out, without asking yet:
   - **Is it behind a server-side flag?** The provider has no flags of its own; the backend enables some features per organization, and the diff shows it: a description that starts with `common.LimitedAvailabilityMessage`, a `common.NewDevelopmentWarning*Modifier` on the attribute, or `common.DevelopmentMessage` for what cannot be enabled on request yet. A change that **adds** such a marker gets no fragment while the flag is off for everyone else: say so, suggest the `skip-changelog` label and its description line (`No changelog: limited availability, announced at general availability`), and remind the author that the entry belongs to the general-availability ticket. A change that **removes** the marker is the general-availability merge request: one `feature` entry that describes the feature as it is now, not its history behind the flag, and says which provider version is needed ("requires provider vX.Y.Z or later"), since the flag is turned on server-side and cuts no release. A merge request that mixes a flagged part and a part every customer sees gets a fragment for the visible part only.
   - **Is anything customer-visible?** Refactors, CI, tests, dependency bumps and changes only to `docs/`, `examples/`, `templates/` or a README get no fragment. A schema description in the Go code is different: when it now says something new or corrects a wrong statement, it is customer-visible and gets a fragment. A rewording with the same meaning does not. Say so and suggest the `skip-changelog` label with the description line CI requires, `No changelog: <why>`, written out with the reason you found. Never write a filler fragment.
   - **Type.** `feature` for a new resource, data source or capability; `enhancement` when an existing one does more or better, or gets a new attribute; `bug`; `security`; `deprecation`; `breaking-change` when users must change their configuration or state to keep working (an attribute removed or renamed without a deprecation, a changed config key, a forced replacement that did not exist before); `note` for anything else worth telling. A `breaking-change` entry also needs a `Breaking change plan: <link>` line in the merge request description (CI fails without it); before choosing it, check whether the old attribute can keep working next to the new one for a release (`DeprecationMessage`, the alias-pair helpers) with a `deprecation` entry instead. The type also decides the version of the next release (`breaking-change` a major, `feature`, `enhancement` and `deprecation` a minor, the others a patch; `prepare_release` has no version input), so choose it for what the change is, not for the release you expect.
   - **Product.** The product the change touches, as `<category>/<subcategory>` from `make changelog-tags` (the live list from the docs repo). A change to the provider itself (configuration, authentication, builds) is `developer-tools/terraform`. A product the list does not name gets its subcategory in the site's `changelogConfig.json` first (a one-line merge request in the docs repo; the check reads the list from the docs repo's `main`, so the fragment can use it once that merge request is merged); `developer-tools/terraform` is never the fallback. `feature`, `security` and `breaking-change` must carry a tag or say `<!-- site: none -->`; use `none` when the change is real but not worth an entry on Crusoe Updates (a small attribute, a plan message). For the other types, add a tag only when the change deserves a site entry.

4. **Ask before writing what the diff cannot answer.** One `AskUserQuestion` call with only the questions that apply, your recommendation as the first option and the reason for it in that option's description. Do not ask what the diff already says (whether the resource is new, which attribute changed, whether a marker was added or removed), and do not ask about the text: show it in step 9 and let the author edit the file. Worth asking:
   - **Fragment or `skip-changelog`**, only when the diff leaves it open: a changed behaviour on an internal path, an effect you cannot name from the customer's side.
   - **Which part the fragment covers**, when the merge request mixes a flagged part and a visible one.
   - **Crusoe Updates or changelog only**, for a `bug` or an `enhancement`. Recommend the site when customers reported the problem, worked around it in their configuration, or have to change something; recommend the changelog alone for a fix few would meet or a small attribute.
   - **Which product**, when two tags fit, or when the list names no subcategory for the product. The product the customer manages wins over `developer-tools/terraform`, which is for the provider's own configuration, authentication and builds. A product the list does not name needs its subcategory added to the site's `changelogConfig.json` (docs repo) before the fragment: say so and ask, rather than fall back to `developer-tools/terraform`.
   - **Which title**, two or three options when the entry goes to the site, at least one naming Terraform or the provider.

   Wait for the answers: they set the type, the tag and the title below.

5. **Write the text for a customer, not for the team.** One or two sentences, outcome-first: lead with what the customer can now do, then the resource or attribute, not the other way around. Address the reader as "you"; never "the customer" or "the user". Resources, attributes and values in backticks, present tense, no ticket numbers, no implementation details, no "in this MR".
   - DO: "You can now place a `crusoe_load_balancer` in a specific VPC by setting `vpc_id`."
   - DON'T: "`crusoe_load_balancer` now takes a `vpc_id` attribute."

   A breaking change also says what a user must do; a fix customers worked around says the workaround can be removed. The text goes verbatim to `CHANGELOG.md`, to the GitHub release notes and, with a tag, to the body of the Crusoe Updates entry (the docs side appends a link to the release). If a page on docs.crusoe.ai covers the feature, end with `See [Page title](https://docs.crusoe.ai/<path>).` using the page's real title, and check with `curl -sI` that the URL answers 200. One link at most; none is fine.

   Cut the mechanism. Too long: "Replacement now depends on which add-ons are set, not on their order: an order-only difference plans as an in-place update that settles after a single apply, with no API call." Enough: "Your cluster is replaced only when you add or remove an add-on; reordering plans as one in-place change that settles after a single apply."

6. **Check every claim before you write the file.** The review bot (`.crusoe-review/changelog-fragment.md`) checks each claim in the text against the code. Do the same check first, with the same table:
   1. Write a before/after table: each input the change touches (resource or data source, argument or attribute, provider configuration or environment variable, plan, apply, import or refresh behaviour, state written by an earlier version, API response, missing or partial value, computed or optional value), what the provider did before and what it does now. Follow every branch of the new code, including plan modifiers, validators, state upgraders and error paths, not only the case the change was written for.
   2. List each claim in the text. "Every", "all", "now" and "no longer" make a claim about every case, not about one.
   3. For each claim, find the code or the test that makes it true. Then look for a case where it is false: the data source next to the resource, an import or a refresh, a value the API leaves out, a fallback, a resource the change does not touch.
   4. Narrow or remove a claim that has an exception. Do not list the exceptions in the text.
   5. On a change across many resources or descriptions, claim "every" only for what a test enforces.
   6. Check the other direction too: each row of the table that a customer can notice, and that no server-side flag hides, needs a sentence. A schema description that now says something new or corrects a wrong statement counts (step 3), and so does a changed plan message. Give an independent change its own block (step 8).

   Example: the bot flagged "Service account authentication now requests the production audience your organization's API uses" (!384). The claim covers all service account authentication, but the provider sends its default audience only when you leave `audience` and `token_url` unset. The text also dropped the `https://` scheme of that value. "When you leave `audience` and `token_url` unset, service account authentication now requests the audience `https://api.cloud.crusoe.ai`" is true for every case.

7. **Write the title** (required with a product tag). One line, at most 70 characters, no trailing period, in the style of the titles on Crusoe Updates: the outcome, not the mechanism ("Manage external load balancers with the Terraform provider"), naming the provider or Terraform when the product alone would not make it obvious. Do not start with "Added" or "Fixed"; the badge on the site says that.

8. **Write the file and validate it.** Exactly this shape, comments after the text:

   ~~~
   ```release-note:<type>
   <text>
   <!-- site: <category>/<subcategory> -->
   <!-- title: <title> -->
   ```
   ~~~

   Then run `make changelog-check FILE=.changelog/<MR>.txt` and fix whatever it reports. If the fragment already exists, update it; add a second block only when the merge request has two independent customer-visible changes.

9. **Show the result** and the decisions behind it, yours and the author's: the type and the release it calls for (patch, minor or major), the product, site entry or not, and what you are still unsure about. Show the before/after table and the claims you checked (step 6), so the author sees what the text rests on. The author owns the fragment and edits the file. Once the branch is pushed, suggest `@crusoe-bot /review terraform` on the merge request: its changelog agent checks the text against the code.
