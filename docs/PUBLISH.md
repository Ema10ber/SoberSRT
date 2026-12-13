# Publishing source updates

Keep the installation, game files, local paths and generated dist directory out of version control. Preserve the license accompanying the upstream patch. Document any licensing changes in NOTICE.md.

Review the staged files from the repository root in Windows PowerShell.

    git diff --cached --stat
    .\scripts\Check-Public.ps1
    .\scripts\Build.ps1
    git diff --cached

The automated check flags common personal paths and credential patterns. Review changes manually as well. Share only redacted log excerpts in issues.

To produce a source archive from a reviewed commit, use git archive. The Windows workflow checks the build without publishing artifacts.
