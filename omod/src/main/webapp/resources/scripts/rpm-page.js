/*
 * Behaviour shared by every page that uses the rwandapharmacymanagement simplePage decorator:
 * left navigation, breadcrumbs, client-side table pagination and searchable dropdowns.
 */
(function() {
    function normalizePath(path) {
        if (!path) {
            return '/';
        }
        var normalized = path;
        while (normalized.length > 1 && normalized.charAt(normalized.length - 1) === '/') {
            normalized = normalized.substring(0, normalized.length - 1);
        }
        return normalized || '/';
    }

    function setOpen(container, isOpen, toggleSelector, linksSelector) {
        if (!container) {
            return;
        }
        var toggle = container.querySelector(toggleSelector);
        var links = container.querySelector(linksSelector);
        container.classList.toggle('is-open', isOpen);
        if (toggle) {
            toggle.setAttribute('aria-expanded', isOpen ? 'true' : 'false');
        }
        if (links) {
            links.setAttribute('aria-hidden', isOpen ? 'false' : 'true');
        }
    }

    function setSectionOpen(section, isOpen) {
        setOpen(section, isOpen, '.rpm-nav-section-toggle', '.rpm-nav-section-links');
    }

    function setGroupOpen(group, isOpen) {
        setOpen(group, isOpen, '.rpm-nav-group-toggle', '.rpm-nav-group-links');
    }

    /** Marks the link for the current page, opens its section and group, and makes sections an accordion. */
    function initializeSidebarNavigation() {
        var currentPath = normalizePath(window.location.pathname || '');
        var sections = document.querySelectorAll('.rpm-nav-section');

        Array.prototype.forEach.call(sections, function(section) {
            var hasActiveLink = false;
            Array.prototype.forEach.call(section.querySelectorAll('.rpm-nav-link'), function(link) {
                var isActive = currentPath === normalizePath(link.pathname || '');
                link.classList.toggle('active', isActive);
                if (isActive) {
                    link.setAttribute('aria-current', 'page');
                    hasActiveLink = true;
                }
            });

            var groups = section.querySelectorAll('.rpm-nav-group');
            Array.prototype.forEach.call(groups, function(group) {
                setGroupOpen(group, !!group.querySelector('.rpm-nav-link.active'));
                var groupToggle = group.querySelector('.rpm-nav-group-toggle');
                if (groupToggle) {
                    groupToggle.addEventListener('click', function(event) {
                        event.stopPropagation();
                        var shouldOpen = !group.classList.contains('is-open');
                        Array.prototype.forEach.call(groups, function(other) {
                            if (other !== group) {
                                setGroupOpen(other, false);
                            }
                        });
                        setGroupOpen(group, shouldOpen);
                    });
                }
            });

            setSectionOpen(section, hasActiveLink);
            var toggle = section.querySelector('.rpm-nav-section-toggle');
            if (toggle) {
                toggle.addEventListener('click', function() {
                    var shouldOpen = !section.classList.contains('is-open');
                    Array.prototype.forEach.call(sections, function(other) {
                        if (other !== section) {
                            setSectionOpen(other, false);
                        }
                    });
                    setSectionOpen(section, shouldOpen);
                });
            }
        });
    }

    /**
     * The decorator only knows a page's title when the page passes pageTitle. Otherwise name the page after its
     * navigation link, so the trail reads Home > Pharmacy > Items rather than ending at Pharmacy.
     */
    function completeBreadcrumbs() {
        if (typeof breadcrumbs === 'undefined' || !Array.isArray(breadcrumbs) || !breadcrumbs.rpmNeedsPageLabel) {
            return;
        }
        var active = document.querySelector('.rpm-nav-link.active');
        var label = active ? (active.textContent || '').trim() : '';
        if (label && active.getAttribute('href') !== breadcrumbs[breadcrumbs.length - 1].link) {
            breadcrumbs.push({ label: label });
            document.title = label + ' - ' + document.title;
        }
    }

    function initializeTablePagination() {
        var tables = document.querySelectorAll('.simple-page-content table');
        for (var tableIndex = 0; tableIndex < tables.length; tableIndex++) {
            (function(table) {
                if (!table || table.getAttribute('data-rpm-pagination-ready') === 'true' || table.getAttribute('data-no-pagination') === 'true') {
                    return;
                }
                var tbody = table.tBodies && table.tBodies.length ? table.tBodies[0] : null;
                if (!tbody) {
                    return;
                }

                var rows = Array.prototype.slice.call(tbody.rows || []);
                if (rows.length <= 10) {
                    return;
                }

                table.setAttribute('data-rpm-pagination-ready', 'true');

                var controls = document.createElement('div');
                controls.className = 'rpm-table-pagination';
                controls.innerHTML =
                    '<div class="rpm-table-pagination-summary"></div>' +
                    '<div class="rpm-table-pagination-actions">' +
                    '<label>Rows per page ' +
                    '<select class="rpm-table-pagination-size">' +
                    '<option value="10">10</option>' +
                    '<option value="20">20</option>' +
                    '<option value="50">50</option>' +
                    '</select>' +
                    '</label>' +
                    '<button type="button" class="rpm-table-pagination-prev">Previous</button>' +
                    '<span class="rpm-table-pagination-page"></span>' +
                    '<button type="button" class="rpm-table-pagination-next">Next</button>' +
                    '</div>';
                if (table.nextSibling) {
                    table.parentNode.insertBefore(controls, table.nextSibling);
                } else {
                    table.parentNode.appendChild(controls);
                }

                var summary = controls.querySelector('.rpm-table-pagination-summary');
                var pageLabel = controls.querySelector('.rpm-table-pagination-page');
                var pageSizeSelect = controls.querySelector('.rpm-table-pagination-size');
                var previousButton = controls.querySelector('.rpm-table-pagination-prev');
                var nextButton = controls.querySelector('.rpm-table-pagination-next');
                var currentPage = 1;
                var pageSize = parseInt(pageSizeSelect.value, 10);

                function visibleRows() {
                    return rows.filter(function(row) {
                        return row.style.display !== 'none';
                    });
                }

                function renderPagination() {
                    rows.forEach(function(row) {
                        row.classList.remove('rpm-page-hidden');
                    });

                    var activeRows = visibleRows();
                    var totalRows = activeRows.length;
                    var totalPages = Math.max(1, Math.ceil(totalRows / pageSize));
                    if (currentPage > totalPages) {
                        currentPage = totalPages;
                    }
                    var startIndex = totalRows === 0 ? 0 : (currentPage - 1) * pageSize;
                    var endIndex = Math.min(startIndex + pageSize, totalRows);

                    for (var rowIndex = 0; rowIndex < activeRows.length; rowIndex++) {
                        if (rowIndex < startIndex || rowIndex >= endIndex) {
                            activeRows[rowIndex].classList.add('rpm-page-hidden');
                        }
                    }

                    if (summary) {
                        if (!totalRows) {
                            summary.textContent = 'No rows';
                        } else {
                            summary.textContent = 'Showing ' + (startIndex + 1) + '-' + endIndex + ' of ' + totalRows;
                        }
                    }
                    if (pageLabel) {
                        pageLabel.textContent = 'Page ' + currentPage + ' of ' + totalPages;
                    }
                    if (previousButton) {
                        previousButton.disabled = currentPage <= 1;
                    }
                    if (nextButton) {
                        nextButton.disabled = currentPage >= totalPages;
                    }
                    controls.style.display = totalRows > pageSize ? 'flex' : (totalRows > 0 ? 'flex' : 'none');
                }

                if (pageSizeSelect) {
                    pageSizeSelect.addEventListener('change', function() {
                        pageSize = parseInt(pageSizeSelect.value, 10) || 10;
                        currentPage = 1;
                        renderPagination();
                    });
                }
                if (previousButton) {
                    previousButton.addEventListener('click', function() {
                        if (currentPage > 1) {
                            currentPage--;
                            renderPagination();
                        }
                    });
                }
                if (nextButton) {
                    nextButton.addEventListener('click', function() {
                        var totalPages = Math.max(1, Math.ceil(visibleRows().length / pageSize));
                        if (currentPage < totalPages) {
                            currentPage++;
                            renderPagination();
                        }
                    });
                }

                if (window.MutationObserver) {
                    var observer = new MutationObserver(function() {
                        rows = Array.prototype.slice.call(tbody.rows || []);
                        renderPagination();
                    });
                    observer.observe(tbody, { childList: true, subtree: true, attributes: true, attributeFilter: ['style'] });
                }

                renderPagination();
            })(tables[tableIndex]);
        }
    }


    function shouldEnhance(select) {
        if (!select || select.multiple || select.getAttribute('data-no-searchable') === 'true') {
            return false;
        }
        if (select.getAttribute('data-searchable-ready') === 'true') {
            return false;
        }
        var explicit = select.getAttribute('data-searchable');
        if (explicit === 'true') {
            return true;
        }
        if (explicit === 'false') {
            return false;
        }
        var optionCount = 0;
        for (var i = 0; i < select.options.length; i++) {
            if ((select.options[i].text || '').trim()) {
                optionCount++;
            }
        }
        return optionCount >= 8;
    }

    function createSearchable(select) {
        select.setAttribute('data-searchable-ready', 'true');

        var wrapper = document.createElement('div');
        wrapper.className = 'rpm-searchable';

        var input = document.createElement('input');
        input.type = 'text';
        input.className = 'rpm-searchable-input';
        input.autocomplete = 'off';
        input.placeholder = select.getAttribute('data-search-placeholder') || 'Type to search';

        var list = document.createElement('div');
        list.className = 'rpm-searchable-list';

        select.style.display = 'none';
        select.parentNode.insertBefore(wrapper, select);
        wrapper.appendChild(input);
        wrapper.appendChild(select);
        wrapper.appendChild(list);

        syncInput();

        input.addEventListener('focus', function() {
            renderList(input.value || '');
        });

        input.addEventListener('input', function() {
            select.value = '';
            input.classList.toggle('is-invalid', !!select.required && !!input.value.trim());
            renderList(input.value || '');
        });

        input.addEventListener('keydown', function(event) {
            var options = list.querySelectorAll('.rpm-searchable-option');
            if (!options.length || !list.classList.contains('active')) {
                return;
            }
            var activeIndex = -1;
            for (var i = 0; i < options.length; i++) {
                if (options[i].classList.contains('is-active')) {
                    activeIndex = i;
                    break;
                }
            }
            if (event.key === 'ArrowDown') {
                event.preventDefault();
                activeIndex = activeIndex < options.length - 1 ? activeIndex + 1 : 0;
                setActive(options, activeIndex);
            } else if (event.key === 'ArrowUp') {
                event.preventDefault();
                activeIndex = activeIndex > 0 ? activeIndex - 1 : options.length - 1;
                setActive(options, activeIndex);
            } else if (event.key === 'Enter') {
                if (activeIndex >= 0) {
                    event.preventDefault();
                    chooseOption(options[activeIndex]);
                }
            } else if (event.key === 'Escape') {
                list.classList.remove('active');
            }
        });

        input.addEventListener('blur', function() {
            window.setTimeout(function() {
                list.classList.remove('active');
                if (select.value) {
                    input.classList.remove('is-invalid');
                    return;
                }
                if (!input.value.trim()) {
                    input.classList.remove('is-invalid');
                    return;
                }
                syncInput();
                input.classList.toggle('is-invalid', !!select.required && !select.value);
            }, 150);
        });

        select.addEventListener('change', syncInput);
        window.addEventListener('resize', positionList);
        window.addEventListener('scroll', positionList, true);

        function syncInput() {
            var selected = select.options[select.selectedIndex];
            input.value = selected && selected.value ? selected.text : '';
            input.classList.remove('is-invalid');
        }

        function renderList(query) {
            list.innerHTML = '';
            var normalized = (query || '').trim().toLowerCase();
            var matches = [];
            for (var i = 0; i < select.options.length; i++) {
                var option = select.options[i];
                var text = (option.text || '').trim();
                if (!text) {
                    continue;
                }
                if (!normalized || text.toLowerCase().indexOf(normalized) !== -1) {
                    matches.push(option);
                }
            }
            if (!matches.length) {
                list.innerHTML = '<div class="rpm-searchable-empty">No matching options found.</div>';
                positionList();
                list.classList.add('active');
                return;
            }
            for (var j = 0; j < matches.length; j++) {
                var optionDiv = document.createElement('div');
                optionDiv.className = 'rpm-searchable-option';
                optionDiv.textContent = matches[j].text;
                optionDiv.setAttribute('data-value', matches[j].value);
                optionDiv.onmousedown = function(event) {
                    event.preventDefault();
                    chooseOption(this);
                };
                list.appendChild(optionDiv);
            }
            positionList();
            list.classList.add('active');
        }

        function chooseOption(optionDiv) {
            var value = optionDiv.getAttribute('data-value') || '';
            select.value = value;
            syncInput();
            list.classList.remove('active');
            var changeEvent;
            if (typeof Event === 'function') {
                changeEvent = new Event('change', { bubbles: true });
            } else {
                changeEvent = document.createEvent('Event');
                changeEvent.initEvent('change', true, true);
            }
            select.dispatchEvent(changeEvent);
        }

        function positionList() {
            var rect = input.getBoundingClientRect();
            list.style.left = rect.left + 'px';
            list.style.top = (rect.bottom + 2) + 'px';
            list.style.width = rect.width + 'px';
        }

        function setActive(options, activeIndex) {
            for (var i = 0; i < options.length; i++) {
                options[i].classList.toggle('is-active', i === activeIndex);
            }
        }
    }

    function initSearchableSelects(root) {
        var scope = root || document;
        var selects = scope.querySelectorAll ? scope.querySelectorAll('select') : [];
        for (var i = 0; i < selects.length; i++) {
            if (shouldEnhance(selects[i])) {
                createSearchable(selects[i]);
            }
        }
    }

    // Registered from <head>, so this runs before standardEmrPage renders the breadcrumbs.
    jq(function() {
        initializeSidebarNavigation();
        completeBreadcrumbs();
        initializeTablePagination();
        initSearchableSelects(document);
        if (window.MutationObserver) {
            var observer = new MutationObserver(function(mutations) {
                for (var i = 0; i < mutations.length; i++) {
                    for (var j = 0; j < mutations[i].addedNodes.length; j++) {
                        var node = mutations[i].addedNodes[j];
                        if (node && node.nodeType === 1) {
                            initSearchableSelects(node);
                        }
                    }
                }
            });
            observer.observe(document.body, { childList: true, subtree: true });
        }
    });
})();
