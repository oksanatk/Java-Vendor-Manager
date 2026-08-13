package dashboard.financial.demo1.mappers;

import java.sql.ResultSet;
import java.sql.SQLException;

import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Component;

import dashboard.financial.demo1.models.Vendor;

@Component
public class VendorRowMapper implements RowMapper<Vendor> {

    @Override
    public Vendor mapRow(ResultSet resultSet, int rowNum) throws SQLException {
        Vendor vendor = new Vendor();
        vendor.setId(resultSet.getInt("id"));
        vendor.setName(resultSet.getString("name"));
        vendor.setLegalName(resultSet.getString("legal_name"));
        vendor.setUeid(resultSet.getString("ueid"));
        vendor.setCageCode(resultSet.getString("cage_code"));
        vendor.setContactEmail(resultSet.getString("contact_email"));
        vendor.setIsDeleted(resultSet.getBoolean("is_deleted"));
        vendor.setCreatedAt(resultSet.getObject("created_at", java.time.OffsetDateTime.class));
        vendor.setUpdatedAt(resultSet.getObject("updated_at", java.time.OffsetDateTime.class));
        vendor.setDeletedAt(resultSet.getObject("deleted_at", java.time.OffsetDateTime.class));
        return vendor;
    }
}
