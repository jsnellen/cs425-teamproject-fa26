
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    if (!request.isUserInRole("admin")
            && !request.isUserInRole("secretary")) {
        response.sendError(HttpServletResponse.SC_FORBIDDEN);
        return;
    }

    String contextPath = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Punch Editor | Time and Attendance System</title>

    <style>
        * {
            box-sizing: border-box;
        }

        body {
            margin: 0;
            padding: 30px 18px;
            background: #dce5d6;
            color: #2d3748;
            font-family: "Segoe UI", Arial, sans-serif;
        }

        .container {
            max-width: 1000px;
            margin: 0 auto;
        }

        header {
            background: #4a5d4e;
            color: white;
            padding: 24px 28px;
            border-radius: 12px;
            margin-bottom: 24px;
        }

        header h1 {
            margin: 0 0 8px;
            font-size: 28px;
        }

        header p {
            margin: 0;
            opacity: 0.9;
        }

        .panel {
            background: white;
            border: 1px solid #b9c7b1;
            border-radius: 12px;
            padding: 24px;
            margin-bottom: 22px;
        }

        h2 {
            color: #4a5d4e;
            font-size: 20px;
            margin: 0 0 18px;
        }

        .form-grid {
            display: grid;
            grid-template-columns: repeat(2, minmax(0, 1fr));
            gap: 18px;
        }

        .field {
            display: flex;
            flex-direction: column;
            gap: 7px;
        }

        label {
            font-weight: 600;
            font-size: 14px;
        }

        input, select {
            width: 100%;
            padding: 11px 12px;
            border: 1px solid #b9c7b1;
            border-radius: 7px;
            background: #fff;
            color: #2d3748;
            font-family: inherit;
            font-size: 14px;
        }

        input:focus, select:focus {
            outline: 2px solid #8da58d;
            border-color: #4a5d4e;
        }

        button {
            border: none;
            border-radius: 7px;
            padding: 11px 17px;
            background: #4a5d4e;
            color: white;
            font-family: inherit;
            font-size: 14px;
            font-weight: 600;
            cursor: pointer;
            transition: background 0.15s;
        }

        button:hover {
            background: #35483a;
        }

        button:disabled {
            opacity: 0.55;
            cursor: not-allowed;
        }

        .secondary-button {
            background: #718477;
        }

        .secondary-button:hover {
            background: #596d5e;
        }

        .delete-button {
            background: #a94442;
            padding: 7px 11px;
        }

        .delete-button:hover {
            background: #843735;
        }

        .actions {
            display: flex;
            gap: 10px;
            flex-wrap: wrap;
            margin-top: 20px;
        }

        .status {
            display: none;
            padding: 12px 15px;
            border-radius: 7px;
            margin-bottom: 18px;
            font-size: 14px;
        }

        .status.success {
            display: block;
            background: #e4f2e5;
            border: 1px solid #a9c9aa;
            color: #315d35;
        }

        .status.error {
            display: block;
            background: #f9e5e3;
            border: 1px solid #dfb0aa;
            color: #8b302b;
        }

        .status.info {
            display: block;
            background: #edf2f5;
            border: 1px solid #c5d1d9;
            color: #405566;
        }

        .table-wrapper {
            width: 100%;
            overflow-x: auto;
        }

        table {
            width: 100%;
            border-collapse: collapse;
            font-size: 13px;
            white-space: nowrap;
        }

        th {
            background: #edf2e9;
            color: #35483a;
            text-align: left;
            padding: 12px 10px;
            border-bottom: 2px solid #b9c7b1;
        }

        td {
            padding: 11px 10px;
            border-bottom: 1px solid #e1e8dc;
        }

        tbody tr:hover {
            background: #f7faf5;
        }

        .empty-row {
            text-align: center;
            color: #718096;
            padding: 25px;
        }

        .summary {
            display: flex;
            justify-content: space-between;
            align-items: center;
            flex-wrap: wrap;
            gap: 12px;
            margin-bottom: 15px;
        }

        .summary strong {
            color: #4a5d4e;
        }

        .total-hours {
            background: #edf2e9;
            border: 1px solid #b9c7b1;
            border-radius: 8px;
            padding: 12px 16px;
        }

        .hidden {
            display: none !important;
        }

        .help-text {
            color: #718096;
            font-size: 13px;
            margin-top: 7px;
            line-height: 1.5;
        }

        .footer {
            text-align: center;
            margin: 25px 0 5px;
        }

        .footer a {
            color: #4a5d4e;
            font-weight: 600;
            text-decoration: none;
        }

        .footer a:hover {
            text-decoration: underline;
        }

        @media (max-width: 650px) {
            body {
                padding: 15px 10px;
            }

            .form-grid {
                grid-template-columns: 1fr;
            }

            .panel {
                padding: 18px;
            }

            header {
                padding: 20px;
            }

            header h1 {
                font-size: 23px;
            }
        }
    </style>
</head>

<body>

<div class="container">

    <header>
        <h1>Punch Editor</h1>
        <p>View and maintain employee clock punches.</p>
    </header>


    <!-- Status messages -->
    <div id="statusMessage" class="status" role="status"
         aria-live="polite"></div>


    <!-- Employee and pay period selection -->
    <section class="panel">

        <h2>Employee and Pay Period</h2>

        <div class="form-grid">

            <div class="field">
                <label for="employeeSelect">Employee</label>
                <select id="employeeSelect">
                    <option value="">Loading employees...</option>
                </select>
            </div>

            <div class="field">
                <label for="weekDate">Pay Period Date</label>
                <input type="date" id="weekDate">
                <div class="help-text">
                    Select any date within the desired Sunday-to-Saturday
                    pay period.
                </div>
            </div>

        </div>

        <div class="actions">
            <button type="button" id="loadButton">
                Load Punch History
            </button>
        </div>

    </section>


    <!-- Punch history -->
    <section class="panel">

        <h2>Punch History</h2>

        <div class="summary">
            <div id="periodLabel">
                Select an employee and pay period to begin.
            </div>

            <div class="total-hours">
                **Total Accrued Hours:**
                <strong id="totalHours">00:00</strong>
            </div>
        </div>

        <div class="table-wrapper">

            <table>
                <thead>
                    <tr>
                        <th>Punch ID</th>
                        <th>Terminal ID</th>
                        <th>Punch Type</th>
                        <th>Date</th>
                        <th>Original Time</th>
                        <th>Adjusted Time</th>
                        <th>Adjustment Rule</th>
                        <th>Accrued Hours</th>
                        <th>Action</th>
                    </tr>
                </thead>

                <tbody id="punchTableBody">
                    <tr>
                        <td colspan="9" class="empty-row">
                            No punch history loaded.
                        </td>
                    </tr>
                </tbody>
            </table>

        </div>

        <p class="help-text">
            Time Out punches are placeholders and do not contribute
            to accrued hours. Delete a placeholder and enter the
            employee's actual Clock Out time when necessary.
        </p>

    </section>


    <!-- Manual punch entry -->
    <section class="panel">

        <h2>Enter Manual Punch</h2>

        <form id="manualPunchForm">

            <div class="form-grid">

                <div class="field">
                    <label for="punchDate">Punch Date</label>
                    <input type="date" id="punchDate" required>
                </div>

                <div class="field">
                    <label for="punchTime">Punch Time</label>
                    <input type="time" id="punchTime" required>
                </div>

                <div class="field">
                    <label for="punchType">Punch Type</label>
                    <select id="punchType" required>
                        <option value="CLOCK_IN">Clock In</option>
                        <option value="CLOCK_OUT">Clock Out</option>
                    </select>
                </div>

                <div class="field">
                    <label>Terminal ID</label>
                    <input type="text" value="0 (Manual Entry)" disabled>
                </div>

            </div>

            <p class="help-text">
                Manual punches are automatically assigned Terminal ID 0.
                Only Clock In and Clock Out punches can be entered.
            </p>

            <div class="actions">
                <button type="submit" id="addPunchButton">
                    Add Manual Punch
                </button>

                <button type="reset" class="secondary-button">
                    Clear Form
                </button>
            </div>

        </form>

    </section>


    <div class="footer">
        <a href="<%= contextPath %>/main/index.jsp">
            &larr; Return to Main Menu
        </a>
    </div>


</div>


<script>
    const contextPath = "<%= contextPath %>";

    const servletURL =
        contextPath + "/main/PunchEditorServlet";


    // ---------------------------------------------------------
    // General interface helpers
    // ---------------------------------------------------------

    function showStatus(message, type) {

        const status = document.getElementById("statusMessage");

        status.textContent = message;
        status.className = "status " + type;
    }


    function clearStatus() {

        const status = document.getElementById("statusMessage");

        status.textContent = "";
        status.className = "status";
    }


    function selectedEmployee() {

        return document.getElementById("employeeSelect").value;
    }


    function selectedWeekDate() {

        return document.getElementById("weekDate").value;
    }


    function validateSelection() {

        if (!selectedEmployee()) {
            showStatus("Please select an employee.", "error");
            return false;
        }

        if (!selectedWeekDate()) {
            showStatus("Please select a pay period date.", "error");
            return false;
        }

        return true;
    }


    async function sendRequest(url, options = {}) {

        const response = await fetch(url, {
            credentials: "same-origin",
            ...options
        });

        if (!response.ok) {
            throw new Error(
                "Server request failed (HTTP " + response.status + ")."
            );
        }

        return await response.json();
    }


    // ---------------------------------------------------------
    // Load employee list
    // ---------------------------------------------------------

    async function loadEmployees() {

        const select = document.getElementById("employeeSelect");

        try {

            const employees = await sendRequest(
                servletURL + "?action=employees"
            );

            select.innerHTML = "";

            const placeholder = document.createElement("option");

            placeholder.value = "";
            placeholder.textContent = "Select an employee";

            select.appendChild(placeholder);


            employees.forEach(employee => {

                const option = document.createElement("option");

                option.value = employee.id;

                option.textContent =
                    employee.name
                    + " | Badge: " + employee.badge
                    + " | " + employee.department;

                select.appendChild(option);
            });


            if (employees.length === 0) {
                showStatus(
                    "No employees with badges were found.",
                    "info"
                );
            }

        }
        catch (error) {

            select.innerHTML =
                '<option value="">Unable to load employees</option>';

            showStatus(
                "Could not load the employee list: " + error.message,
                "error"
            );
        }
    }


    // ---------------------------------------------------------
    // Load punch history
    // ---------------------------------------------------------

    async function loadPunchHistory() {

        clearStatus();

        if (!validateSelection()) {
            return;
        }

        const body = document.getElementById("punchTableBody");

        body.innerHTML =
            '<tr><td colspan="9" class="empty-row">Loading punches...</td></tr>';


        const params = new URLSearchParams({
            action: "history",
            employeeId: selectedEmployee(),
            weekDate: selectedWeekDate()
        });


        try {

            const data = await sendRequest(
                servletURL + "?" + params.toString()
            );

            if (data.error) {
                throw new Error(data.error);
            }

            document.getElementById("periodLabel").textContent =
                data.employee + " | " + data.periodLabel;

            document.getElementById("totalHours").textContent =
                data.totalHours;


            body.innerHTML = "";


            if (!data.punches || data.punches.length === 0) {

                body.innerHTML =
                    '<tr><td colspan="9" class="empty-row">'
                    + 'No punches found for this pay period.'
                    + '</td></tr>';

                return;
            }


            data.punches.forEach(punch => {

                const row = document.createElement("tr");

                const values = [
                    punch.id,
                    punch.terminalId,
                    punch.type,
                    punch.date,
                    punch.originalTime,
                    punch.adjustedTime,
                    punch.adjustment,
                    punch.hours || " "
                ];


                values.forEach(value => {

                    const cell = document.createElement("td");

                    cell.textContent = value;

                    row.appendChild(cell);
                });


                const actionCell = document.createElement("td");

                const deleteButton =
                    document.createElement("button");

                deleteButton.type = "button";
                deleteButton.className = "delete-button";
                deleteButton.textContent = "Delete";

                deleteButton.addEventListener("click", () => {
                    deletePunch(punch.id);
                });

                actionCell.appendChild(deleteButton);

                row.appendChild(actionCell);

                body.appendChild(row);
            });

        }
        catch (error) {

            body.innerHTML =
                '<tr><td colspan="9" class="empty-row">'
                + 'Unable to retrieve punch history.'
                + '</td></tr>';

            showStatus(
                "Could not load punch history: " + error.message,
                "error"
            );
        }
    }


    // ---------------------------------------------------------
    // Add a manual punch
    // ---------------------------------------------------------

    document.getElementById("manualPunchForm")
        .addEventListener("submit", async function(event) {

            event.preventDefault();

            clearStatus();

            if (!validateSelection()) {
                return;
            }


            const date =
                document.getElementById("punchDate").value;

            const time =
                document.getElementById("punchTime").value;

            const type =
                document.getElementById("punchType").value;


            if (!date || !time) {

                showStatus(
                    "Please enter both a date and a time.",
                    "error"
                );

                return;
            }


            const button =
                document.getElementById("addPunchButton");

            button.disabled = true;


            const params = new URLSearchParams({
                action: "create",
                employeeId: selectedEmployee(),
                weekDate: selectedWeekDate(),
                date: date,
                time: time,
                type: type
            });


            try {

                const data = await sendRequest(servletURL, {
                    method: "POST",
                    headers: {
                        "Content-Type":
                            "application/x-www-form-urlencoded"
                    },
                    body: params.toString()
                });


                if (!data.success) {
                    throw new Error(
                        data.error || "The punch could not be added."
                    );
                }


                showStatus(data.message, "success");

                document.getElementById("manualPunchForm").reset();

                await loadPunchHistory();

            }
            catch (error) {

                showStatus(
                    "Could not add the manual punch: " + error.message,
                    "error"
                );

            }
            finally {

                button.disabled = false;

            }

        });


    // ---------------------------------------------------------
    // Delete an existing punch
    // ---------------------------------------------------------

    async function deletePunch(punchId) {

        const confirmed = confirm(
            "Are you sure you want to delete Punch ID "
            + punchId + "?\n\nThis action cannot be undone."
        );

        if (!confirmed) {
            return;
        }


        clearStatus();


        const params = new URLSearchParams({
            action: "delete",
            employeeId: selectedEmployee(),
            weekDate: selectedWeekDate(),
            punchId: punchId
        });


        try {

            const data = await sendRequest(servletURL, {
                method: "POST",
                headers: {
                    "Content-Type":
                        "application/x-www-form-urlencoded"
                },
                body: params.toString()
            });


            if (!data.success) {
                throw new Error(
                    data.error || "The punch could not be deleted."
                );
            }


            showStatus(data.message, "success");

            await loadPunchHistory();

        }
        catch (error) {

            showStatus(
                "Could not delete the punch: " + error.message,
                "error"
            );

        }
    }


    // ---------------------------------------------------------
    // Event listeners
    // ---------------------------------------------------------

    document.getElementById("loadButton")
        .addEventListener("click", loadPunchHistory);


    // Initialize the page.
    loadEmployees();

</script>

</body>
</html>

