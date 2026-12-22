;; htmlize (code block highlighting) is vendored in .packages, so builds need no network.
(require 'package)
(setq package-user-dir (expand-file-name "./.packages"))
(package-initialize)

(require 'ox-publish)

;; Resolved at load time: during export, relative paths follow the exported file.
(defconst site-content-dir (expand-file-name "./content"))

(defun site-page (info)
  "Return the path of the page being exported, relative to content/."
  (file-relative-name (plist-get info :input-file) site-content-dir))

(defun site-header (info)
  "Return the shared header, marking the section the current page belongs to."
  (let* ((page (site-page info))
         (section (if (string-prefix-p "blog/" page) "writings.org" page))
         (tag (if (string= page "index.org") "h1" "div")))
    (concat
     (format "<%s class=\"site-title\"><a href=\"/\">Edward Sun</a></%s>\n<nav class=\"site-nav\">\n" tag tag)
     (mapconcat
      (lambda (item)
        (format "<a href=\"/%s.html\"%s>%s</a>"
                (car item)
                (if (string= section (concat (car item) ".org")) " aria-current=\"page\"" "")
                (cdr item)))
      '(("papers" . "Papers") ("writings" . "Writings") ("contact" . "Contact"))
      "\n")
     "\n</nav>")))

(defun site-suffix-title (output _backend info)
  "Append the site name to the <title> of every page except the homepage."
  (if (string= (site-page info) "index.org")
      output
    (replace-regexp-in-string "</title>" " – Edward Sun</title>" output t t)))

(add-to-list 'org-export-filter-final-output-functions #'site-suffix-title)

(setq org-html-validation-link nil
      org-html-head-include-scripts nil
      org-html-head-include-default-style nil
      org-html-metadata-timestamp-format "%B %-d, %Y"
      org-html-doctype "html5"
      org-html-divs '((preamble "header" "site-header")
                      (content "main" "content")
                      (postamble "footer" "postamble"))
      org-html-head "<link rel=\"stylesheet\" href=\"/assets/site.css\">
<meta property=\"og:site_name\" content=\"Edward Sun\">
<meta property=\"og:image\" content=\"https://edwardosunny.github.io/assets/me.jpeg\">
<meta name=\"twitter:card\" content=\"summary\">")

;; Keep the publish cache local to avoid permission issues in shared dirs.
(setq org-publish-timestamp-directory "./.org-timestamps/")

(setq org-publish-project-alist
      (list
       (list "org-site:main"
             :recursive t
             :base-directory "./content"
             :publishing-function 'org-html-publish-to-html
             :publishing-directory "./public"
             :html-preamble #'site-header
             ;; %T is the build date, %c the Emacs and Org versions.
             :html-postamble "<p>Last updated: %T</p>\n<p>%c</p>"
             :with-author nil
             :with-toc nil
             :section-numbers nil
             :time-stamp-file nil)
       (list "org-site:assets"
             :recursive t
             :base-directory "./assets"
             :base-extension "css\\|png\\|jpg\\|jpeg\\|gif\\|svg\\|webp"
             :publishing-directory "./public/assets"
             :publishing-function 'org-publish-attachment)))

;; Regenerate everything, ignoring the cache.
(org-publish-all t)

(message "Build Complete!")
