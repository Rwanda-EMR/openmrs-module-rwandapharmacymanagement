<%
    ui.decorateWith("rwandapharmacymanagement", "simplePage")
    def patientIdMap = binding.hasVariable("patientIdentifierByRequestId") && patientIdentifierByRequestId ? patientIdentifierByRequestId : [:]
    def batchMap = binding.hasVariable("batchOptionsByRequestLineId") && batchOptionsByRequestLineId ? batchOptionsByRequestLineId : [:]
    def prescriptionMap = binding.hasVariable("prescriptionDetailByRequestLineId") && prescriptionDetailByRequestLineId ? prescriptionDetailByRequestLineId : [:]
    def sourceHintMap = binding.hasVariable("sourcePharmacyHintByRequestLineId") && sourcePharmacyHintByRequestLineId ? sourcePharmacyHintByRequestLineId : [:]
    def remainingMap = binding.hasVariable("remainingQuantityByRequestLineId") && remainingQuantityByRequestLineId ? remainingQuantityByRequestLineId : [:]
    def selectionError = binding.hasVariable("dispensingSelectionError") ? dispensingSelectionError : null
    def viewOnlyMode = binding.hasVariable("viewOnly") && viewOnly ? true : false
    def consumableRequest = selectedRequest?.requestType?.toString() == 'CONSUMABLE'
    def paymentExceptionChoices = binding.hasVariable("paymentExceptionTypes") && paymentExceptionTypes ? paymentExceptionTypes : []
    def canApprovePaymentException = binding.hasVariable("canApprovePaymentException") && canApprovePaymentException ? true : false
    def paymentExceptionApproved = selectedRequest?.paymentExceptionApproved ? true : false
    def paymentSatisfied = selectedRequest?.paymentConfirmed || paymentExceptionApproved
    def userName = { user -> user?.personName?.toString() ?: user?.username ?: '' }
    def requesterName = { request ->
        request?.orderingProvider?.name ?: userName(request?.creator)
    }
    def esc = { value -> ui.escapeHtml(value == null ? '' : value.toString()) }
    def qty = { value ->
        if (value == null) {
            return ''
        }
        value instanceof BigDecimal ? value.stripTrailingZeros().toPlainString() : value.toString()
    }
    // "1 Tablet · Oral · THREE A DAY · 3 Days", skipping whatever the order does not have
    def sig = { details ->
        [
            [details.dose, details.doseUnits].findAll { it }.join(' '),
            details.route,
            details.frequency,
            [details.duration, details.durationUnits].findAll { it }.join(' ')
        ].findAll { it }.join(' · ')
    }
    def noun = consumableRequest ? 'item' : 'drug'
    def pageHeading = viewOnlyMode ? (consumableRequest ? 'View consumable request' : 'View prescription') : (consumableRequest ? 'Dispense consumables' : 'Dispense medication')
    def refreshPaymentLink = activePharmacy ? ui.pageLink('rwandapharmacymanagement', 'dispense/withOrder', [requestId: selectedRequest?.patientDispensingRequestId, viewOnly: viewOnlyMode, pharmacyLocationId: activePharmacy.pharmacyLocationId, refreshPayments: true]) : ''
%>

<div class="rpm-page-header">
    <h2>${ pageHeading }</h2>
    <% if (activePharmacy) { %><span class="rpm-page-context">at <strong>${ esc(activePharmacy.name) }</strong></span><% } %>
</div>

<% if (selectionError) { %>
<div class="rpm-notice rpm-notice--error">${ esc(selectionError) }</div>
<% } %>

<% if (pharmacySelectionRequired) { %>
<div class="rpm-notice rpm-notice--warning">
    <form method="get" class="rpm-inline-form">
        <span><strong>Choose a pharmacy</strong> for ${ esc(pharmacySelectionLocationName ?: 'your current location') } before continuing.</span>
        <% if (selectedRequest) { %><input type="hidden" name="requestId" value="${ selectedRequest.patientDispensingRequestId }"/><% } %>
        <select name="pharmacyLocationId" required="required" aria-label="Pharmacy">
            <option value="">Select pharmacy</option>
            <% pharmacySelectionOptions.each { %><option value="${ it.pharmacyLocationId }">${ esc(it.name) }</option><% } %>
        </select>
        <button type="submit" class="confirm">Use pharmacy</button>
    </form>
</div>
<% } else if (!activePharmacy) { %>
<div class="rpm-notice rpm-notice--warning">No pharmacy is configured for ${ esc(pharmacySelectionLocationName ?: 'your current location') }.</div>
<% } else { %>

<% if (paymentRefreshRequested) { %>
<div class="rpm-notice rpm-notice--success">Payment status refreshed.</div>
<% } %>

<% if (!selectedRequest) { %>
<% /* ===================== No request loaded: pick one from the queue ===================== */ %>
<section class="rpm-card">
    <form method="get" class="rpm-request-picker">
        <% if (viewOnlyMode) { %><input type="hidden" name="viewOnly" value="true"/><% } %>
        <label for="rpm-request-select">Queued request</label>
        <div class="rpm-request-picker-row">
            <select name="requestId" id="rpm-request-select" data-search-placeholder="Search by patient ID or name">
                <option value="">Select a request to serve</option>
                <% requests.each { request -> %>
                <option value="${ request.patientDispensingRequestId }">
                    ${ esc(patientIdMap[request.patientDispensingRequestId] ?: '') } - ${ esc(request.patient?.personName ?: '') }${ requesterName(request) ? ' - requested by ' + esc(requesterName(request)) : '' }
                </option>
                <% } %>
            </select>
            <button type="submit" class="confirm">Open</button>
        </div>
        <p class="rpm-help">
            ${ requests ? requests.size() + ' request' + (requests.size() == 1 ? '' : 's') + ' waiting.' : 'No requests are waiting at this pharmacy.' }
            <a href="${ refreshPaymentLink }">Refresh payment status</a> if a patient has just paid.
            Or go <a href="${ ui.pageLink('rwandapharmacymanagement', 'queue/patientQueue') }">back to the patient queue</a>.
        </p>
    </form>
</section>

<% } else { %>
<% /* ===================== Request loaded ===================== */ %>
<section class="rpm-patient-bar">
    <div class="rpm-patient-bar-main">
        <div class="rpm-patient-name">${ esc(selectedRequest.patient?.personName ?: '') }</div>
        <div class="rpm-patient-meta">
            <span><span class="rpm-label">Patient ID</span> ${ esc(patientIdMap[selectedRequest.patientDispensingRequestId] ?: '') }</span>
            <% if (requestTargetDescriptionById[selectedRequest.patientDispensingRequestId]) { %>
            <span><span class="rpm-label">For</span> ${ esc(requestTargetDescriptionById[selectedRequest.patientDispensingRequestId]) }</span>
            <% } %>
            <% if (requesterName(selectedRequest)) { %>
            <span><span class="rpm-label">Requested by</span> ${ esc(requesterName(selectedRequest)) }</span>
            <% } %>
        </div>
    </div>
    <div class="rpm-patient-bar-side">
        <% if (selectedRequest.paymentConfirmed) { %>
        <span class="rpm-status rpm-status--success"><i class="icon-ok"></i> Paid</span>
        <% } else if (paymentExceptionApproved) { %>
        <span class="rpm-status rpm-status--special">Exception approved</span>
        <% } else { %>
        <span class="rpm-status rpm-status--warning"><i class="icon-time"></i> Not paid</span>
        <% } %>
        <div class="rpm-patient-bar-links">
            <a href="${ refreshPaymentLink }"><i class="icon-refresh"></i> Refresh payment</a>
            <a href="${ ui.pageLink('rwandapharmacymanagement', 'dispense/withOrder', viewOnlyMode ? [viewOnly: true] : [:]) }"><i class="icon-exchange"></i> Change request</a>
        </div>
    </div>
</section>

<% if (paymentExceptionApproved) { %>
<div class="rpm-notice rpm-notice--special">
    <strong>Dispensing authorized without confirmed payment.</strong>
    Reason: <strong>${ esc(selectedRequest.paymentExceptionType ?: '') }</strong>${ selectedRequest.paymentExceptionReason ? ' - ' + esc(selectedRequest.paymentExceptionReason) : '' }.
    ${ selectedRequest.paymentExceptionApprovedBy ? 'Approved by ' + esc(userName(selectedRequest.paymentExceptionApprovedBy)) : '' }
    ${ selectedRequest.paymentExceptionApprovedDate ? ' on ' + selectedRequest.paymentExceptionApprovedDate.format('dd/MMM/yyyy HH:mm') : '' }
    <% if (selectedRequest.paymentExceptionNote) { %><div class="rpm-help">Note: ${ esc(selectedRequest.paymentExceptionNote) }</div><% } %>
</div>
<% } else if (!selectedRequest?.paymentConfirmed && canApprovePaymentException) { %>
<section class="rpm-card rpm-card--warning">
    <h3>Not paid yet: authorize a dispense exception?</h3>
    <p class="rpm-help">Use this only when dispensing is approved even though billing has not confirmed payment.</p>
    <div class="rpm-form-grid">
        <div>
            <label for="rpm-exception-type">Exception type</label>
            <select name="paymentExceptionType" id="rpm-exception-type" form="payment-exception-form" required="required">
                <option value="">Select reason type</option>
                <% paymentExceptionChoices.each { type -> %>
                <option value="${ type.name() }">${ type.name().replace('_', ' ') }</option>
                <% } %>
            </select>
        </div>
        <div>
            <label for="rpm-exception-reason">Reason</label>
            <input type="text" name="paymentExceptionReason" id="rpm-exception-reason" form="payment-exception-form" required="required" placeholder="e.g. approved by finance, emergency, system down"/>
        </div>
        <div class="rpm-form-grid-full">
            <label for="rpm-exception-note">Note <span class="rpm-optional">(optional)</span></label>
            <textarea name="paymentExceptionNote" id="rpm-exception-note" form="payment-exception-form" rows="2"></textarea>
        </div>
    </div>
    <form method="post" id="payment-exception-form" class="rpm-form-actions rpm-form-actions--end">
        <input type="hidden" name="requestId" value="${ selectedRequest.patientDispensingRequestId }"/>
        <input type="hidden" name="action" value="approvePaymentException"/>
        <% if (viewOnlyMode) { %><input type="hidden" name="viewOnly" value="true"/><% } %>
        <button type="submit" class="confirm">Approve dispense exception</button>
    </form>
</section>
<% } else if (!selectedRequest?.paymentConfirmed) { %>
<div class="rpm-notice rpm-notice--warning">
    <strong>Waiting for payment.</strong> You cannot approve dispensing without confirmed payment. Ask a user with payment exception rights to authorize this request, or refresh the payment status once the patient has paid.
</div>
<% } %>

<%
    def lines = selectedRequest.lines ?: []
    def openLineCount = lines.count { line ->
        def remaining = remainingMap[line.patientDispensingRequestLineId] != null ? remainingMap[line.patientDispensingRequestLineId] : line.requestedQuantity
        (remaining ?: 0) > 0
    }
%>
<form method="post" id="serve-request-form">
    <input type="hidden" name="requestId" value="${ selectedRequest.patientDispensingRequestId }"/>
    <% if (viewOnlyMode) { %><input type="hidden" name="viewOnly" value="true"/><% } %>

    <%
        def colCount = 9
        def today = new Date().clearTime()
        def daysUntil = { date -> date ? (int) ((date.time - today.time) / 86400000L) : null }
    %>
    <div class="rpm-section-heading">
        <h3>${ consumableRequest ? 'Items' : 'Medications' } <span class="rpm-count">${ lines.size() }</span></h3>
        <span class="rpm-help">${ openLineCount } to dispense${ lines.size() - openLineCount > 0 ? ', ' + (lines.size() - openLineCount) + ' closed' : '' }. Batches are filled earliest expiry first; change a quantity to split across batches.</span>
    </div>

    <div class="rpm-table-scroll">
    <table class="rpm-rx-table" data-no-pagination="true">
        <thead>
        <tr>
            <th scope="col">${ consumableRequest ? 'Item' : 'Medication' }</th>
            <th scope="col">${ consumableRequest ? 'Unit' : 'How to take' }</th>
            <th scope="col" class="rpm-num">${ consumableRequest ? 'Requested' : 'Prescribed' }</th>
            <th scope="col">Batch</th>
            <th scope="col">Expiry</th>
            <th scope="col" class="rpm-num">In stock</th>
            <th scope="col" class="rpm-num">Give</th>
            <th scope="col">Status</th>
            <th scope="col"><span class="rpm-visually-hidden">Actions</span></th>
        </tr>
        </thead>
    <% lines.each { line ->
        def lineId = line.patientDispensingRequestLineId
        def details = prescriptionMap[lineId] ?: [:]
        def options = batchMap[lineId] ?: []
        def sourceHint = sourceHintMap[lineId]
        def remainingQty = remainingMap[lineId] != null ? remainingMap[lineId] : line.requestedQuantity
        def lineServed = (remainingQty ?: 0) <= 0
        def lineUnavailable = line.lineStatus?.toString() == 'UNAVAILABLE'
        def lineHidden = line.item?.visibleToRequesters == false
        def lineNotBillable = line.billable == false
        def partlyServed = !lineServed && line.requestedQuantity != null && remainingQty != null && remainingQty < line.requestedQuantity
        def itemName = esc(line.item?.name)
    %>
        <tbody class="rpm-rx-line ${ lineServed ? 'is-closed' : '' }" data-remaining-qty="${ remainingQty ?: 0 }">
        <%
            // The item's own cells, shown on its first row only.
            def itemCells = {
                def how = consumableRequest ? esc(line.unitOfMeasure ?: '') : esc(sig(details))
                """<td class="rpm-rx-name">${ itemName }${ lineNotBillable ? ' <span class="rpm-status rpm-status--special" title="Excluded from billing: ' + esc(line.billingExclusionReason ?: 'no reason recorded') + '">Not billable</span>' : '' }</td>
            <td class="rpm-rx-how">${ how }${ details.instructions ? ' <span class="rpm-rx-note">· ' + esc(details.instructions) + '</span>' : '' }</td>
            <td class="rpm-num">${ qty(line.requestedQuantity) }${ partlyServed ? '<span class="rpm-rx-left">' + qty(remainingQty) + ' left</span>' : '' }</td>"""
            }
            def actionCell = lineServed ? '<td></td>' : """<td class="rpm-rx-action"><button type="button" class="rpm-row-action js-unavailable-toggle" title="Not available in any pharmacy" aria-label="Mark ${ itemName } as not available in any pharmacy"><i class="icon-ban-circle"></i></button></td>"""
        %>
        <% if (lineServed) { %>
        <tr>
            ${ itemCells() }
            <td colspan="4">${ lineUnavailable ? 'Not available in any pharmacy.' : 'Already given in full.' }</td>
            <td><span class="rpm-status ${ lineUnavailable ? 'rpm-status--muted' : 'rpm-status--success' }">${ lineUnavailable ? 'Closed' : 'Served' }</span></td>
            <td></td>
        </tr>
        <% } else if (lineHidden) { %>
        <tr>
            ${ itemCells() }
            <td colspan="4">Hidden from requesters, so it cannot be dispensed. Treat it as unavailable unless the main pharmacy makes it visible again.</td>
            <td><span class="rpm-status rpm-status--warning">Hidden</span></td>
            ${ actionCell }
        </tr>
        <% } else if (!options) { %>
        <tr>
            ${ itemCells() }
            <td colspan="4">No stock here.
                <% if (sourceHint) { %><strong>${ esc(sourceHint) }</strong> has it.<% } else { %>Not available in any pharmacy.<% } %>
            </td>
            <td><span class="rpm-status rpm-status--warning">Out of stock</span></td>
            ${ actionCell }
        </tr>
        <% } else { %>
        <% options.eachWithIndex { balance, index ->
            def days = daysUntil(balance.expiryDate)
            def expiringSoon = days != null && days <= 90
        %>
        <tr class="${ index > 0 ? 'rpm-rx-cont' : '' }">
            <% if (index == 0) { %>
            ${ itemCells() }
            <% } else { %>
            <td class="rpm-rx-cont-label" colspan="3">↳ batch ${ index + 1 }</td>
            <% } %>
            <td class="rpm-rx-batch">
                <input type="hidden" name="requestLineId" value="${ lineId }"/>
                <input type="hidden" name="itemId" value="${ line.item?.itemId }"/>
                <input type="hidden" name="batchNumber" value="${ esc(balance.batchNumber ?: '') }"/>
                <input type="hidden" name="expiryDate" value="${ balance.expiryDate ? balance.expiryDate.format('yyyy-MM-dd') : '' }"/>
                ${ esc(balance.batchNumber ?: '') }
            </td>
            <td class="${ expiringSoon ? 'rpm-rx-expiring' : '' }"${ expiringSoon ? ' title="Expires in ' + days + ' days"' : '' }>
                <% if (expiringSoon) { %><i class="icon-warning-sign"></i> <% } %>${ balance.expiryDate ? balance.expiryDate.format('dd MMM yyyy') : '' }
            </td>
            <td class="rpm-num">${ qty(balance.quantityOnHand ?: 0) }</td>
            <td class="rpm-num">
                <input type="number"
                       step="0.01"
                       min="0"
                       max="${ balance.quantityOnHand ?: 0 }"
                       name="quantity"
                       class="serve-qty-input"
                       aria-label="Quantity of ${ itemName } to give from batch ${ esc(balance.batchNumber ?: '') }"
                       data-available="${ balance.quantityOnHand ?: 0 }"
                       value="0"
                       ${ viewOnlyMode ? 'disabled="disabled"' : '' }/>
            </td>
            <% if (index == 0) { %>
            <td><span class="rpm-status js-allocation-status"></span></td>
            ${ actionCell }
            <% } else { %>
            <td></td>
            <td></td>
            <% } %>
        </tr>
        <% } %>
        <% if (sourceHint) { %>
        <tr class="rpm-rx-cont">
            <td colspan="3"></td>
            <td colspan="${ colCount - 3 }" class="rpm-rx-hint">This pharmacy cannot give it all. Request the rest from <strong>${ esc(sourceHint) }</strong>.</td>
        </tr>
        <% } %>
        <% } %>
        <% if (!lineServed) { %>
        <tr class="rpm-rx-confirm" hidden>
            <td colspan="${ colCount }">
                <div class="rpm-confirm-inline">
                    <span>Close <strong>${ itemName }</strong> from the queue? The patient will not receive it from any pharmacy.</span>
                    <button type="submit" class="confirm" name="markUnavailableLineId" value="${ lineId }">Yes, close it</button>
                    <button type="button" class="cancel js-unavailable-cancel">Keep it</button>
                </div>
            </td>
        </tr>
        <% } %>
        </tbody>
    <% } %>
    </table>
    </div>

    <div class="rpm-form-actions">
        <a class="button cancel" href="${ ui.pageLink('rwandapharmacymanagement', 'queue/patientQueue') }">Back to queue</a>
        <% if (viewOnlyMode) { %>
        <a class="button confirm" href="${ ui.pageLink('rwandapharmacymanagement', 'dispense/withOrder', [requestId: selectedRequest.patientDispensingRequestId]) }">Open serve form</a>
        <% } else if (!paymentSatisfied) { %>
        <span class="rpm-status rpm-status--warning">Waiting for payment or exception approval</span>
        <% } else if (openLineCount > 0) { %>
        <button type="submit" class="confirm" id="serve-submit">${ consumableRequest ? 'Serve this request' : 'Serve this prescription' }</button>
        <% } %>
    </div>
</form>
<% } %>
<% } %>

<script type="text/javascript">
    (function () {
        var viewOnly = ${ viewOnlyMode ? 'true' : 'false' };
        var form = document.getElementById('serve-request-form');
        if (!form) {
            return;
        }

        function parseNumber(value) {
            var parsed = parseFloat(value || '0');
            return isNaN(parsed) ? 0 : parsed;
        }

        function round(value) {
            return Math.round(value * 100) / 100;
        }

        function showError(message) {
            if (window.emr && emr.errorMessage) {
                emr.errorMessage(message);
            } else {
                window.alert(message);
            }
        }

        // Each medication is one <tbody>: its batch rows, hint row and confirmation row.
        function lines() {
            return form.querySelectorAll('tbody.rpm-rx-line');
        }

        function qtyInputs(line) {
            return line.querySelectorAll('.serve-qty-input');
        }

        function lineName(line) {
            var cell = line.querySelector('.rpm-rx-name');
            return cell ? cell.firstChild.textContent.trim() : 'this item';
        }

        /** Totals a medication's batch quantities and shows Ready / Short / Too many in its status cell. */
        function updateAllocation(line) {
            var remaining = parseNumber(line.getAttribute('data-remaining-qty'));
            var total = 0;
            Array.prototype.forEach.call(qtyInputs(line), function (input) {
                total += parseNumber(input.value);
            });
            var status = line.querySelector('.js-allocation-status');
            if (status) {
                var label, kind;
                if (total > remaining + 0.0001) {
                    label = 'Too many';
                    kind = 'error';
                } else if (Math.abs(total - remaining) <= 0.0001) {
                    label = 'Ready';
                    kind = 'success';
                } else if (total > 0) {
                    label = 'Short';
                    kind = 'warning';
                } else {
                    label = 'Not giving';
                    kind = 'muted';
                }
                status.textContent = label + ' ' + round(total) + '/' + round(remaining);
                status.className = 'rpm-status js-allocation-status rpm-status--' + kind;
            }
            return total;
        }

        function allocateFifo() {
            Array.prototype.forEach.call(lines(), function (line) {
                var remaining = parseNumber(line.getAttribute('data-remaining-qty'));
                Array.prototype.forEach.call(qtyInputs(line), function (input) {
                    var allocate = remaining > 0 ? Math.min(remaining, parseNumber(input.getAttribute('data-available'))) : 0;
                    input.value = allocate > 0 ? round(allocate) : 0;
                    remaining -= allocate;
                });
                updateAllocation(line);
            });
        }

        function validateServeForm() {
            if (window.__serveSubmitting) {
                return false;
            }
            var activeSubmit = window.__serveSubmitButton || null;
            if (activeSubmit && activeSubmit.name === 'markUnavailableLineId') {
                return true;
            }
            var total = 0;
            var all = lines();
            for (var i = 0; i < all.length; i++) {
                var allocated = updateAllocation(all[i]);
                if (allocated > parseNumber(all[i].getAttribute('data-remaining-qty')) + 0.0001) {
                    showError('You are giving more ' + lineName(all[i]) + ' than is left to dispense.');
                    return false;
                }
                total += allocated;
            }
            if (!(total > 0)) {
                showError('Enter at least one quantity to give before serving.');
                return false;
            }
            window.__serveSubmitting = true;
            Array.prototype.forEach.call(form.querySelectorAll('button[type="submit"]'), function (button) {
                button.disabled = true;
            });
            if (activeSubmit) {
                activeSubmit.textContent = '${ consumableRequest ? 'Serving request...' : 'Serving prescription...' }';
            }
            return true;
        }

        // The row's "not available anywhere" icon opens a confirmation row before anything is submitted.
        Array.prototype.forEach.call(form.querySelectorAll('.js-unavailable-toggle'), function (toggle) {
            var line = toggle.closest('tbody.rpm-rx-line');
            var confirmRow = line.querySelector('.rpm-rx-confirm');
            toggle.addEventListener('click', function () {
                confirmRow.hidden = !confirmRow.hidden;
            });
            confirmRow.querySelector('.js-unavailable-cancel').addEventListener('click', function () {
                confirmRow.hidden = true;
                toggle.focus();
            });
        });

        if (!viewOnly) {
            Array.prototype.forEach.call(form.querySelectorAll('button[type="submit"]'), function (button) {
                button.addEventListener('click', function () {
                    window.__serveSubmitButton = this;
                });
            });
            form.onsubmit = validateServeForm;
            allocateFifo();
            Array.prototype.forEach.call(form.querySelectorAll('.serve-qty-input'), function (input) {
                input.addEventListener('input', function () {
                    updateAllocation(this.closest('tbody.rpm-rx-line'));
                });
            });
        } else {
            Array.prototype.forEach.call(lines(), updateAllocation);
        }
    })();
</script>
