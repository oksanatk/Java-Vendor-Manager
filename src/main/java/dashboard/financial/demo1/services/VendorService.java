package dashboard.financial.demo1.services;

import java.util.List;

import org.springframework.stereotype.Service;

import dashboard.financial.demo1.dao.VendorDao;
import dashboard.financial.demo1.models.Vendor;

@Service
public class VendorService {

    private final VendorDao vendorDao;

    public VendorService(VendorDao vendorDao) {
        this.vendorDao = vendorDao;
    }

    public List<Vendor> getActiveVendors() {
        return vendorDao.findAllActive();
    }

    public Vendor getActiveVendor(int id) {
        return vendorDao.findActiveById(id)
                .orElseThrow(() -> new IllegalArgumentException("Active vendor not found: " + id));
    }

    public Vendor createVendor(Vendor vendor) {
        validateNewVendor(vendor);

        // TODO: Call the SAM.gov API with vendor.getUeid() and record the verification result.
        // TODO: Save the result of that verification in compliance_logs.

        return vendorDao.create(vendor);
    }

    public Vendor updateVendor(int id, Vendor requestedVendor) {
        validateEditableVendorFields(requestedVendor);
        Vendor existingVendor = getActiveVendor(id);

        // UEID and legal name are intentionally immutable after the vendor is created.
        requestedVendor.setUeid(existingVendor.getUeid());
        requestedVendor.setLegalName(existingVendor.getLegalName());
        requestedVendor.setCageCode(existingVendor.getCageCode());

        return vendorDao.update(id, requestedVendor)
                .orElseThrow(() -> new IllegalArgumentException("Active vendor not found: " + id));
    }

    public void softDeleteVendor(int id) {
        if (!vendorDao.softDelete(id)) {
            throw new IllegalArgumentException("Active vendor not found: " + id);
        }
    }

    private void validateNewVendor(Vendor vendor) {
        requireText(vendor.getName(), "name");
        requireText(vendor.getLegalName(), "legalName");
        requireText(vendor.getUeid(), "ueid");
        requireText(vendor.getCageCode(), "cageCode");
        requireText(vendor.getContactEmail(), "contactEmail");
    }

    private void validateEditableVendorFields(Vendor vendor) {
        requireText(vendor.getName(), "name");
        requireText(vendor.getContactEmail(), "contactEmail");
    }

    private void requireText(String value, String fieldName) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(fieldName + " is required.");
        }
    }
}
