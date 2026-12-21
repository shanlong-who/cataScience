This updates cataScience from 3.0.0 to 3.1.0. The classroom now guides learners through seven steps and adds a teaching mode. The update fixes blank join keys, stale join previews after key changes, and report metadata. The exported interface is unchanged.

I checked the submitted source archive with R CMD check --as-cran on Windows 11 using R 4.6.2. R-devel was unavailable on the build machine. The check included incoming checks, tests, vignette rebuilds, and the PDF and HTML manuals. There were no errors, warnings or notes.
