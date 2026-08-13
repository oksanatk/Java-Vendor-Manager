package dashboard.financial.demo1.controllers;

import java.net.URI;
import java.util.List;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import dashboard.financial.demo1.models.Vendor;
import dashboard.financial.demo1.services.VendorService;

@RestController
@RequestMapping("/api/vendors")
public class VendorController {

    private final VendorService vendorService;

    public VendorController(VendorService vendorService) {
        this.vendorService = vendorService;
    }

    @GetMapping
    public List<Vendor> getActiveVendors() {
        return vendorService.getActiveVendors();
    }

    @GetMapping("/{id}")
    public Vendor getActiveVendor(@PathVariable int id) {
        return vendorService.getActiveVendor(id);
    }

    @PostMapping
    public ResponseEntity<Vendor> createVendor(@RequestBody Vendor vendor) {
        Vendor createdVendor = vendorService.createVendor(vendor);
        URI location = ServletUriComponentsBuilder.fromCurrentRequest()
                .path("/{id}")
                .buildAndExpand(createdVendor.getId())
                .toUri();
        return ResponseEntity.created(location).body(createdVendor);
    }

    @PutMapping("/{id}")
    public Vendor updateVendor(@PathVariable int id, @RequestBody Vendor vendor) {
        return vendorService.updateVendor(id, vendor);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> softDeleteVendor(@PathVariable int id) {
        vendorService.softDeleteVendor(id);
        return ResponseEntity.noContent().build();
    }
}
