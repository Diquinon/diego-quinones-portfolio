"use strict";

// ============================================================
// MUREX DATAMART - TREASURY REPORTING DASHBOARD
// JavaScript Dashboard Controller
// ============================================================

const API_URL = "/api/dashboard";
let charts = {};
let allCounterpartyRiskRecords = [];

// ============================================================
// FORMATTING
// ============================================================

function formatNumber(value) {
    if (value === null || value === undefined || value === "") {
        return "-";
    }

    return Number(value).toLocaleString("en-US", {
        maximumFractionDigits: 2
    });
}

function escapeHTML(value) {
    return String(value ?? "-").replace(/[&<>"']/g, char => ({
        "&": "&amp;",
        "<": "&lt;",
        ">": "&gt;",
        '"': "&quot;",
        "'": "&#039;"
    })[char]);
}

function badge(value) {
    const status = String(value || "").toUpperCase();

    const success = [
        "MATCHED", "SETTLED", "ACTIVE", "NORMAL"
    ];

    const warning = [
        "WARNING", "PARTIAL", "PARTIAL_SETTLEMENT",
        "NO_LIMIT"
    ];

    const danger = [
        "NOT_SETTLED", "CANCELLED", "ERROR",
        "FAILED", "MISMATCH", "CRITICAL"
    ];

    let type = "warning";

    if (success.includes(status)) type = "success";
    if (warning.includes(status)) type = "warning";
    if (danger.includes(status)) type = "danger";

    return `<span class="badge ${type}">${escapeHTML(status)}</span>`;
}

// ============================================================
// TABLE GENERATOR
// ============================================================

function populateTable(elementId, records, columns) {
    const tbody = document.getElementById(elementId);

    if (!tbody) return;

    if (!records || records.length === 0) {
        tbody.innerHTML = `
            <tr>
                <td colspan="${columns.length}">
                    No records available
                </td>
            </tr>
        `;
        return;
    }

    tbody.innerHTML = records.map(record => {
        return `<tr>${columns.map(column => {
            const value = record[column.key];

            if (column.format === "number") {
                return `<td>${formatNumber(value)}</td>`;
            }

            if (column.format === "badge") {
                return `<td>${badge(value)}</td>`;
            }

            return `<td>${escapeHTML(value)}</td>`;
        }).join("")}</tr>`;
    }).join("");
}

// ============================================================
// KPI INDICATORS - CASHFLOW
// ============================================================

function updateKPIs(data) {
    const kpi = data.reconciliation_kpis?.data?.[0];

    if (!kpi) return;

    const elements = {
        "total-cashflows": kpi.total_cashflows,
        "matched-cashflows": kpi.matched_cashflows,
        "partial-cashflows": kpi.partial_cashflows,
        "pending-cashflows": kpi.pending_cashflows,
        "matched-label": kpi.matched_cashflows,
        "partial-label": kpi.partial_cashflows,
        "pending-label": kpi.pending_cashflows
    };

    Object.entries(elements).forEach(([id, value]) => {
        const element = document.getElementById(id);

        if (element) {
            element.textContent = value ?? 0;
        }
    });

    const total = Number(kpi.total_cashflows) || 0;

    const percentage = value =>
        total > 0 ? (value / total * 100) : 0;

    const bars = {
        "matched-bar": Number(kpi.matched_cashflows) || 0,
        "partial-bar": Number(kpi.partial_cashflows) || 0,
        "pending-bar": Number(kpi.pending_cashflows) || 0
    };

    Object.entries(bars).forEach(([id, value]) => {
        const element = document.getElementById(id);

        if (element) {
            element.style.width = percentage(value) + "%";
        }
    });
}

// ============================================================
// CHART MANAGEMENT
// ============================================================

function destroyCharts() {
    Object.values(charts).forEach(chart => {
        if (chart) chart.destroy();
    });

    charts = {};
}

function createChart(id, config) {
    const canvas = document.getElementById(id);

    if (!canvas || typeof Chart === "undefined") return;

    if (charts[id]) {
        charts[id].destroy();
    }

    charts[id] = new Chart(canvas, config);
}

function chartOptions() {
    return {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
            legend: {
                labels: {
                    color: "#cbd5e1",
                    padding: 18
                }
            }
        }
    };
}

// ============================================================
// 1. SETTLEMENT DISTRIBUTION
// ============================================================

function createSettlementChart(data) {
    const kpi = data.reconciliation_kpis?.data?.[0];

    if (!kpi) return;

    createChart("settlement-chart", {
        type: "doughnut",

        data: {
            labels: [
                "Matched",
                "Partial",
                "Pending",
                "Differences"
            ],

            datasets: [{
                data: [
                    Number(kpi.matched_cashflows) || 0,
                    Number(kpi.partial_cashflows) || 0,
                    Number(kpi.pending_cashflows) || 0,
                    Number(kpi.difference_cashflows) || 0
                ],

                backgroundColor: [
                    "#35bf91",
                    "#e8b347",
                    "#e56c78",
                    "#9b83d5"
                ],

                borderWidth: 0
            }]
        },

        options: chartOptions()
    });
}

// ============================================================
// 2. DAILY POSITIONS
// ============================================================

function createPositionsChart(data) {
    const records = data.daily_position?.data || [];
    const grouped = {};

    records.forEach(record => {
        const label = `${record.book_code} - ${record.currency}`;

        grouped[label] = (grouped[label] || 0) +
            (Number(record.active_trade_count) || 0);
    });

    createChart("positions-chart", {
        type: "bar",

        data: {
            labels: Object.keys(grouped),

            datasets: [{
                label: "Active Trades",
                data: Object.values(grouped),
                backgroundColor: "#d8ad4e",
                borderRadius: 6
            }]
        },

        options: {
            ...chartOptions(),

            scales: {
                x: {
                    ticks: { color: "#cbd5e1" },
                    grid: { display: false }
                },

                y: {
                    beginAtZero: true,
                    ticks: {
                        color: "#cbd5e1",
                        precision: 0
                    },
                    grid: {
                        color: "rgba(255,255,255,0.08)"
                    }
                }
            }
        }
    });
}

// ============================================================
// 3. CASHFLOW ANALYSIS
// ============================================================

function createCashflowChart(data) {
    const records = data.reconciliation_summary?.data || [];

    const currencies = [
        ...new Set(records.map(record => record.currency))
    ];

    const statuses = [
        "MATCHED",
        "PARTIAL_SETTLEMENT",
        "NOT_SETTLED",
        "SETTLEMENT_DIFFERENCE"
    ];

    const colors = [
        "#35bf91",
        "#e8b347",
        "#e56c78",
        "#9b83d5"
    ];

    const datasets = statuses.map((status, index) => ({
        label: status.replaceAll("_", " "),

        data: currencies.map(currency => {
            const record = records.find(item =>
                item.currency === currency &&
                item.reconciliation_result === status
            );

            return Number(record?.total_cashflows) || 0;
        }),

        backgroundColor: colors[index],
        borderRadius: 4
    }));

    createChart("cashflow-chart", {
        type: "bar",

        data: {
            labels: currencies,
            datasets
        },

        options: {
            ...chartOptions(),

            scales: {
                x: {
                    stacked: true,
                    ticks: { color: "#cbd5e1" },
                    grid: { display: false }
                },

                y: {
                    stacked: true,
                    beginAtZero: true,
                    ticks: {
                        color: "#cbd5e1",
                        precision: 0
                    },
                    grid: {
                        color: "rgba(255,255,255,0.08)"
                    }
                }
            }
        }
    });
}

// ============================================================
// 4. COUNTERPARTY EXPOSURE
// ============================================================

function createCounterpartyChart(data) {
    const records = data.counterparty_exposure?.data || [];

    if (records.length === 0) return;

    const counterparties = [
        ...new Set(records.map(record => record.counterparty_name))
    ];

    const currencies = [
        ...new Set(records.map(record => record.currency))
    ];

    const colors = [
        "#d8ad4e",
        "#35bf91",
        "#668ee8",
        "#e56c78",
        "#9b83d5"
    ];

    const datasets = currencies.map((currency, index) => ({
        label: currency,

        data: counterparties.map(counterparty => {
            const record = records.find(item =>
                item.counterparty_name === counterparty &&
                item.currency === currency
            );

            return Number(
                record?.exposure_concentration_pct
            ) || 0;
        }),

        backgroundColor: colors[index % colors.length],
        borderRadius: 5
    }));

    createChart("counterparty-chart", {
        type: "bar",

        data: {
            labels: counterparties,
            datasets
        },

        options: {
            ...chartOptions(),

            scales: {
                x: {
                    ticks: { color: "#cbd5e1" },
                    grid: { display: false }
                },

                y: {
                    beginAtZero: true,
                    max: 100,

                    ticks: {
                        color: "#cbd5e1",
                        callback: value => value + "%"
                    },

                    title: {
                        display: true,
                        text: "Exposure Concentration (%)",
                        color: "#cbd5e1"
                    },

                    grid: {
                        color: "rgba(255,255,255,0.08)"
                    }
                }
            }
        }
    });
}

// ============================================================
// 5. COUNTERPARTY RISK FILTERS
// ============================================================

const riskFilterControls = {
    counterparty: null,
    currency: null,
    status: null,
    reset: null
};

function getRiskFilterControls() {
    return {
        counterparty: document.getElementById(
            "risk-filter-counterparty"
        ),

        currency: document.getElementById(
            "risk-filter-currency"
        ),

        status: document.getElementById(
            "risk-filter-status"
        ),

        reset: document.getElementById(
            "risk-filter-reset"
        )
    };
}

function setRiskFilterOptions(select, values, allLabel) {
    if (!select) return;

    const previousValue = select.value;

    const options = [
        new Option(allLabel, "")
    ];

    values.forEach(value => {
        if (value !== null && value !== undefined && value !== "") {
            options.push(new Option(String(value), String(value)));
        }
    });

    select.replaceChildren(...options);

    const exists = Array.from(select.options).some(
        option => option.value === previousValue
    );

    select.value = exists ? previousValue : "";
}

function initializeRiskFilters() {
    Object.assign(riskFilterControls, getRiskFilterControls());

    const records = allCounterpartyRiskRecords;

    const uniqueSorted = field => [
        ...new Set(
            records
                .map(record => record[field])
                .filter(value =>
                    value !== null &&
                    value !== undefined &&
                    String(value).trim() !== ""
                )
                .map(String)
        )
    ].sort((a, b) => a.localeCompare(b));

    setRiskFilterOptions(
        riskFilterControls.counterparty,
        uniqueSorted("counterparty_name"),
        "All Counterparties"
    );

    setRiskFilterOptions(
        riskFilterControls.currency,
        uniqueSorted("currency"),
        "All Currencies"
    );

    setRiskFilterOptions(
        riskFilterControls.status,
        uniqueSorted("risk_status").map(value => value.toUpperCase()),
        "All Risk Statuses"
    );

    const selects = [
        riskFilterControls.counterparty,
        riskFilterControls.currency,
        riskFilterControls.status
    ];

    selects.forEach(select => {
        if (!select || select.dataset.riskFilterBound === "true") {
            return;
        }

        select.addEventListener("change", renderFilteredRisk);

        select.dataset.riskFilterBound = "true";
    });

    const reset = riskFilterControls.reset;

    if (reset && reset.dataset.riskResetBound !== "true") {
        reset.addEventListener("click", () => {
            selects.forEach(select => {
                if (select) select.value = "";
            });

            renderFilteredRisk();
        });

        reset.dataset.riskResetBound = "true";
    }
}

function getFilteredCounterpartyRiskRecords() {
    const counterpartyValue =
        riskFilterControls.counterparty?.value || "";

    const currencyValue =
        riskFilterControls.currency?.value || "";

    const statusValue =
        (riskFilterControls.status?.value || "").toUpperCase();

    return allCounterpartyRiskRecords.filter(record => {
        const matchesCounterparty =
            !counterpartyValue ||
            String(record.counterparty_name || "") === counterpartyValue;

        const matchesCurrency =
            !currencyValue ||
            String(record.currency || "") === currencyValue;

        const matchesStatus =
            !statusValue ||
            String(record.risk_status || "").toUpperCase() === statusValue;

        return matchesCounterparty &&
            matchesCurrency &&
            matchesStatus;
    });
}

// ============================================================
// 6. COUNTERPARTY RISK KPI
// ============================================================

function updateRiskKPIs(records) {
    const warnings = records.filter(record =>
        String(record.risk_status).toUpperCase() === "WARNING"
    ).length;

    const critical = records.filter(record =>
        String(record.risk_status).toUpperCase() === "CRITICAL"
    ).length;

    const noLimit = records.filter(record =>
        String(record.risk_status).toUpperCase() === "NO_LIMIT"
    ).length;

    const currencies = new Set(
        records.map(record => record.currency).filter(Boolean)
    );

    const counterparties = new Set(
        records.map(record => record.counterparty_name).filter(Boolean)
    );

    const values = {
        "risk-counterparties": counterparties.size,
        "risk-exposure": currencies.size,
        "risk-warnings": warnings,
        "risk-critical": critical,
        "risk-no-limit": noLimit
    };

    Object.entries(values).forEach(([id, value]) => {
        const element = document.getElementById(id);

        if (element) element.textContent = value;
    });
}

// ============================================================
// 7. COUNTERPARTY EXPOSURE TABLE
// ============================================================

function renderRiskTable(records) {
    const tbody = document.getElementById("risk-table");

    if (!tbody) return;

    if (records.length === 0) {
        tbody.innerHTML = `
            <tr>
                <td colspan="8">
                    No records match the selected filters
                </td>
            </tr>
        `;
        return;
    }

    tbody.innerHTML = records.map(record => `
        <tr>
            <td>${escapeHTML(record.counterparty_name)}</td>
            <td>${escapeHTML(record.counterparty_country)}</td>
            <td>${escapeHTML(record.currency)}</td>
            <td>${formatNumber(record.exposure_amount)}</td>
            <td>${formatNumber(record.approved_limit)}</td>
            <td>${formatNumber(record.limit_utilization_pct)}%</td>
            <td>${formatNumber(record.available_limit)}</td>
            <td>${badge(record.risk_status)}</td>
        </tr>
    `).join("");
}

// ============================================================
// 8. TREASURY RISK ALERT MONITORING
// ============================================================

function renderRiskAlerts(records) {
    const tbody = document.getElementById("risk-alert-table");

    if (!tbody) return;

    const priority = {
        CRITICAL: 1,
        NO_LIMIT: 2,
        WARNING: 3,
        NORMAL: 4
    };

    const alerts = records
        .filter(record =>
            ["CRITICAL", "WARNING", "NO_LIMIT"].includes(
                String(record.risk_status || "").toUpperCase()
            )
        )
        .sort((a, b) => {
            const first =
                priority[String(a.risk_status).toUpperCase()] || 5;

            const second =
                priority[String(b.risk_status).toUpperCase()] || 5;

            return first - second;
        });

    if (alerts.length === 0) {
        tbody.innerHTML = `
            <tr>
                <td colspan="7">
                    No active risk alerts
                </td>
            </tr>
        `;
        return;
    }

    tbody.innerHTML = alerts.map(record => {
        const status = String(record.risk_status || "").toUpperCase();

        let description = "Limit utilization within warning threshold";

        if (status === "CRITICAL") {
            description = "Approved limit reached or exceeded";
        } else if (status === "WARNING") {
            description = "Limit utilization at or above warning threshold";
        } else if (status === "NO_LIMIT") {
            description = "Exposure without configured approved limit";
        }

        return `
            <tr>
                <td>${escapeHTML(record.counterparty_name)}</td>
                <td>${escapeHTML(record.currency)}</td>
                <td>${formatNumber(record.exposure_amount)}</td>
                <td>${formatNumber(record.approved_limit)}</td>
                <td>${formatNumber(record.limit_utilization_pct)}%</td>
                <td>${badge(status)}</td>
                <td>${escapeHTML(description)}</td>
            </tr>
        `;
    }).join("");
}

// ============================================================
// 9. COUNTERPARTY RISK CHARTS
// ============================================================

function renderRiskCharts(records) {
    const labels = records.map(record =>
        `${record.counterparty_name} - ${record.currency}`
    );

    const utilization = records.map(record =>
        Number(record.limit_utilization_pct) || 0
    );

    const colors = records.map(record => {
        const status = String(record.risk_status || "").toUpperCase();

        if (status === "CRITICAL") return "#e56c78";
        if (status === "WARNING") return "#e8b347";
        if (status === "NO_LIMIT") return "#9b83d5";

        return "#35bf91";
    });

    createChart("risk-utilization-chart", {
        type: "bar",

        data: {
            labels,

            datasets: [{
                label: "Limit Utilization (%)",
                data: utilization,
                backgroundColor: colors,
                borderRadius: 5
            }]
        },

        options: {
            ...chartOptions(),

            scales: {
                x: {
                    ticks: { color: "#cbd5e1" },
                    grid: { display: false }
                },

                y: {
                    beginAtZero: true,
                    max: Math.max(
                        100,
                        ...utilization.map(value => Math.ceil(value / 10) * 10)
                    ),

                    ticks: {
                        color: "#cbd5e1",
                        callback: value => value + "%"
                    },

                    title: {
                        display: true,
                        text: "Approved Limit Utilization (%)",
                        color: "#cbd5e1"
                    },

                    grid: {
                        color: "rgba(255,255,255,0.08)"
                    }
                }
            },

            plugins: {
                ...chartOptions().plugins,

                tooltip: {
                    callbacks: {
                        label: context =>
                            context.dataset.label + ": " +
                            context.parsed.y.toFixed(2) + "%"
                    }
                }
            }
        }
    });

    const normal = records.filter(record =>
        String(record.risk_status).toUpperCase() === "NORMAL"
    ).length;

    const warning = records.filter(record =>
        String(record.risk_status).toUpperCase() === "WARNING"
    ).length;

    const critical = records.filter(record =>
        String(record.risk_status).toUpperCase() === "CRITICAL"
    ).length;

    const noLimit = records.filter(record =>
        String(record.risk_status).toUpperCase() === "NO_LIMIT"
    ).length;

    createChart("risk-status-chart", {
        type: "doughnut",

        data: {
            labels: [
                "Normal",
                "Warning",
                "Critical",
                "No Limit"
            ],

            datasets: [{
                data: [
                    normal,
                    warning,
                    critical,
                    noLimit
                ],

                backgroundColor: [
                    "#35bf91",
                    "#e8b347",
                    "#e56c78",
                    "#9b83d5"
                ],

                borderWidth: 0
            }]
        },

        options: chartOptions()
    });
}

// ============================================================
// 10. COUNTERPARTY RISK RENDER
// ============================================================

function renderFilteredRisk() {
    const records = getFilteredCounterpartyRiskRecords();

    updateRiskKPIs(records);
    renderRiskTable(records);
    renderRiskAlerts(records);
    renderRiskCharts(records);

    const count = document.getElementById("risk-filter-count");

    if (count) {
        count.textContent =
            `Showing ${records.length} of ${allCounterpartyRiskRecords.length} records`;
    }
}

function renderCounterpartyRisk(data) {
    allCounterpartyRiskRecords =
        data.counterparty_risk?.data || [];

    initializeRiskFilters();
    renderFilteredRisk();
}

// ============================================================
// 11. RENDER ALL CHARTS
// ============================================================

function renderCharts(data) {
    destroyCharts();

    if (typeof Chart === "undefined") {
        console.error("Chart.js is not loaded.");
        return;
    }

    createSettlementChart(data);
    createPositionsChart(data);
    createCashflowChart(data);
    createCounterpartyChart(data);
}

// ============================================================
// 12. RENDER ALL REPORTS
// ============================================================

function renderReports(data) {
    updateKPIs(data);

    // TRADE BLOTTER

    populateTable(
        "trades-table",
        data.trade_blotter?.data,
        [
            { key: "trade_id" },
            { key: "trade_date" },
            { key: "book_code" },
            { key: "counterparty_name" },
            { key: "product_type" },
            { key: "currency" },
            { key: "notional", format: "number" },
            { key: "trade_status", format: "badge" }
        ]
    );

    // DAILY POSITIONS

    populateTable(
        "positions-table",
        data.daily_position?.data,
        [
            { key: "trade_date" },
            { key: "book_code" },
            { key: "product_type" },
            { key: "currency" },
            { key: "active_trade_count", format: "number" },
            { key: "net_signed_notional", format: "number" },
            { key: "illustrative_market_value", format: "number" }
        ]
    );

    // CASHFLOW RECONCILIATION

    populateTable(
        "cashflows-table",
        data.cashflow_reconciliation?.data,
        [
            { key: "cashflow_id" },
            { key: "counterparty_name" },
            { key: "due_date" },
            { key: "currency" },
            { key: "expected_amount", format: "number" },
            { key: "effective_settled_amount", format: "number" },
            { key: "outstanding_amount", format: "number" },
            { key: "reconciliation_result", format: "badge" }
        ]
    );

    // RECONCILIATION SUMMARY

    populateTable(
        "summary-table",
        data.reconciliation_summary?.data,
        [
            { key: "reconciliation_result", format: "badge" },
            { key: "currency" },
            { key: "total_cashflows", format: "number" },
            { key: "total_expected", format: "number" },
            { key: "total_settled", format: "number" },
            { key: "total_outstanding", format: "number" },
            { key: "total_variance", format: "number" }
        ]
    );

    // DATA QUALITY

    populateTable(
        "quality-table",
        data.data_quality?.data,
        [
            { key: "exception_type", format: "badge" },
            { key: "business_key" },
            { key: "exception_detail" }
        ]
    );

    // CHARTS

    renderCharts(data);

    // COUNTERPARTY RISK

    renderCounterpartyRisk(data);

    // LAST UPDATE

    const lastUpdate = document.getElementById("last-update");

    if (lastUpdate) {
        lastUpdate.textContent =
            "Last update: " + new Date().toLocaleTimeString();
    }
}

// ============================================================
// 13. LOAD DASHBOARD DATA
// ============================================================

async function loadDashboard() {
    const lastUpdate = document.getElementById("last-update");

    try {
        if (lastUpdate) {
            lastUpdate.textContent = "Updating...";
        }

        const response = await fetch(API_URL, {
            cache: "no-store"
        });

        if (!response.ok) {
            throw new Error("API response: " + response.status);
        }

        const data = await response.json();

        if (data.status === "ERROR") {
            throw new Error(data.message);
        }

        renderReports(data);

        console.log("Murex Dashboard successfully updated.");

    } catch (error) {
        console.error("Dashboard error:", error);

        if (lastUpdate) {
            lastUpdate.textContent = "Error loading data";
        }

        alert(
            "Error connecting to reporting API: " +
            error.message
        );
    }
}

// ============================================================
// 14. APPLICATION INITIALIZATION
// ============================================================

document.addEventListener("DOMContentLoaded", () => {
    loadDashboard();
});