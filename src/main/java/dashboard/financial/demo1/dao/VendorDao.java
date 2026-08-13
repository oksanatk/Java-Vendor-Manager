package dashboard.financial.demo1.dao;

import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import dashboard.financial.demo1.mappers.VendorRowMapper;
import dashboard.financial.demo1.models.Vendor;

@Repository
public class VendorDao {

    private final JdbcTemplate jdbcTemplate;
    private final VendorRowMapper vendorRowMapper;

    public VendorDao(JdbcTemplate jdbcTemplate, VendorRowMapper vendorRowMapper) {
        this.jdbcTemplate = jdbcTemplate;
        this.vendorRowMapper = vendorRowMapper;
    }

    public List<Vendor> findAllActive() {
        String sql = "SELECT * FROM vendors WHERE is_deleted = FALSE ORDER BY name";
        return jdbcTemplate.query(sql, vendorRowMapper);
    }

    public Optional<Vendor> findActiveById(int id) {
        String sql = "SELECT * FROM vendors WHERE id = ? AND is_deleted = FALSE";
        return jdbcTemplate.query(sql, vendorRowMapper, id).stream().findFirst();
    }

    public Vendor create(Vendor vendor) {
        String sql = """
                INSERT INTO vendors (name, legal_name, ueid, cage_code, contact_email)
                VALUES (?, ?, ?, ?, ?)
                RETURNING *
                """;
        return jdbcTemplate.queryForObject(
                sql,
                vendorRowMapper,
                vendor.getName(),
                vendor.getLegalName(),
                vendor.getUeid(),
                vendor.getCageCode(),
                vendor.getContactEmail());
    }

    public Optional<Vendor> update(int id, Vendor vendor) {
        String sql = """
                UPDATE vendors
                SET name = ?, contact_email = ?, updated_at = CURRENT_TIMESTAMP
                WHERE id = ? AND is_deleted = FALSE
                RETURNING *
                """;
        return jdbcTemplate.query(
                sql,
                vendorRowMapper,
                vendor.getName(),
                vendor.getContactEmail(),
                id).stream().findFirst();
    }

    public boolean softDelete(int id) {
        String sql = """
                UPDATE vendors
                SET is_deleted = TRUE,
                    deleted_at = CURRENT_TIMESTAMP,
                    updated_at = CURRENT_TIMESTAMP
                WHERE id = ? AND is_deleted = FALSE
                """;
        return jdbcTemplate.update(sql, id) == 1;
    }
}
