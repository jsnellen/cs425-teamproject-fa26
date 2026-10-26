package edu.jsu.mcis.cs425.teamproject;

import java.io.File;
import java.io.InputStream;
import java.sql.Connection;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import net.sf.jasperreports.engine.JasperRunManager;
import com.github.cliftonlabs.json_simple.*;

/**
 * <p>A class for running reports.</p>
 * @author JSU
 */
public class ReportRunner {
    
    private final AppProperties properties;
    
    private final DateTimeFormatter dtf = DateTimeFormatter.ofPattern("MM/dd/yyyy hh:mm:ss a");
    
    private final String REPORTS_DIRECTORY;
    
    public ReportRunner() {
        
        this.properties = new AppProperties();
        this.REPORTS_DIRECTORY = properties.getProperty("reports.directory");
        
    }
    
    /**
    * <p>Run the Badge Summary Report, returning the output as PDF data.</p>
    * @param departmentid A database ID representing the department for the
    * employee badges included in the report.  If this value is null, all badges
    * from all departments will be included.
    * @return An array of bytes containing the PDF data, which can be written
    * to a file or returned to a Web client.
    */
    public byte[] getBadgeReportAsPDF(Integer departmentid) {
        
        byte[] pdf = new byte[0];
        
        try (Connection conn = AppUtilities.getConnection()) {

            if (conn != null && conn.isValid(0)) {
                
                conn.setReadOnly(true);
                
                String filename = properties.getProperty("reports.file.badgereport");
                InputStream reportFile = Thread.currentThread().getContextClassLoader().getResourceAsStream(REPORTS_DIRECTORY + File.separator + filename);
                
                HashMap<String, Object> parameters = new HashMap<>();
                parameters.put("subtitle", "Generated: " + dtf.format(LocalDateTime.now()));
                parameters.put("departmentid", departmentid);

                pdf = JasperRunManager.runReportToPdf(reportFile, parameters, conn);

            }
            
        }
        catch (Exception e) { e.printStackTrace(); }
        
        return pdf;
        
    }
    
}
