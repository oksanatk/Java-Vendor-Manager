const vendorTableBody = document.querySelector("#vendor-table-body");
const emptyState = document.querySelector("#empty-state");
const message = document.querySelector("#message");
const vendorDialog = document.querySelector("#vendor-dialog");
const vendorForm = document.querySelector("#vendor-form");
const dialogTitle = document.querySelector("#vendor-dialog-title");
const vendorId = document.querySelector("#vendor-id");
const legalName = document.querySelector("#legal-name");
const ueid = document.querySelector("#ueid");
const cageCode = document.querySelector("#cage-code");

document.querySelector("#create-vendor-button").addEventListener("click", openCreateForm);
document.querySelector("#close-dialog-button").addEventListener("click", closeVendorDialog);
document.querySelector("#cancel-button").addEventListener("click", closeVendorDialog);
vendorForm.addEventListener("submit", saveVendor);

loadVendors();

async function loadVendors() {
    try {
        const vendors = await request("/api/vendors");
        renderVendors(vendors);
    } catch (error) {
        showMessage(error.message, "error");
    }
}

function renderVendors(vendors) {
    vendorTableBody.innerHTML = "";
    emptyState.hidden = vendors.length !== 0;

    vendors.forEach((vendor) => {
        const row = document.createElement("tr");
        row.innerHTML = `
            <td>${escapeHtml(vendor.contactEmail)}</td>
            <td>${escapeHtml(vendor.name)}</td>
            <td>${escapeHtml(vendor.legalName)}</td>
            <td>${escapeHtml(vendor.ueid)}</td>
            <td>${escapeHtml(vendor.cageCode)}</td>
            <td>
                <button class="text-button" type="button" data-action="edit" data-id="${vendor.id}">Edit</button>
                <button class="text-button danger-button" type="button" data-action="delete" data-id="${vendor.id}">Delete</button>
            </td>
        `;
        vendorTableBody.appendChild(row);
    });
}

vendorTableBody.addEventListener("click", async (event) => {
    const button = event.target.closest("button[data-action]");
    if (!button) {
        return;
    }

    const id = button.dataset.id;
    if (button.dataset.action === "edit") {
        await openEditForm(id);
    }
    if (button.dataset.action === "delete") {
        await deleteVendor(id);
    }
});

function openCreateForm() {
    vendorForm.reset();
    vendorId.value = "";
    dialogTitle.textContent = "Create vendor";
    legalName.readOnly = false;
    ueid.readOnly = false;
    cageCode.readOnly = false;
    vendorDialog.showModal();
}

async function openEditForm(id) {
    try {
        const vendor = await request(`/api/vendors/${id}`);
        vendorId.value = vendor.id;
        document.querySelector("#vendor-name").value = vendor.name;
        legalName.value = vendor.legalName;
        ueid.value = vendor.ueid;
        cageCode.value = vendor.cageCode;
        document.querySelector("#contact-email").value = vendor.contactEmail;
        dialogTitle.textContent = "Edit vendor";
        legalName.readOnly = true;
        ueid.readOnly = true;
        cageCode.readOnly = true;
        vendorDialog.showModal();
    } catch (error) {
        showMessage(error.message, "error");
    }
}

async function saveVendor(event) {
    event.preventDefault();
    const id = vendorId.value;
    const vendor = {
        name: document.querySelector("#vendor-name").value.trim(),
        legalName: legalName.value.trim(),
        ueid: ueid.value.trim(),
        cageCode: cageCode.value.trim(),
        contactEmail: document.querySelector("#contact-email").value.trim()
    };

    try {
        await request(id ? `/api/vendors/${id}` : "/api/vendors", {
            method: id ? "PUT" : "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(vendor)
        });
        closeVendorDialog();
        showMessage(id ? "Vendor updated." : "Vendor created.", "success");
        await loadVendors();
    } catch (error) {
        showMessage(error.message, "error");
    }
}

async function deleteVendor(id) {
    if (!window.confirm("Soft-delete this vendor? It will be hidden from the active vendor list.")) {
        return;
    }

    try {
        await request(`/api/vendors/${id}`, { method: "DELETE" });
        showMessage("Vendor soft-deleted.", "success");
        await loadVendors();
    } catch (error) {
        showMessage(error.message, "error");
    }
}

function closeVendorDialog() {
    vendorDialog.close();
}

async function request(url, options = {}) {
    const response = await fetch(url, options);
    if (!response.ok) {
        const errorBody = await response.json().catch(() => null);
        const detail = errorBody?.message || errorBody?.detail || errorBody?.error;
        throw new Error(detail || `Request failed (${response.status}).`);
    }
    return response.status === 204 ? null : response.json();
}

function showMessage(text, type) {
    message.textContent = text;
    message.className = `message ${type}`;
}

function escapeHtml(value) {
    const element = document.createElement("div");
    element.textContent = value ?? "";
    return element.innerHTML;
}
