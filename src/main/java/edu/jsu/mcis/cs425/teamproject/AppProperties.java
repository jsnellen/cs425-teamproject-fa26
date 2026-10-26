package edu.jsu.mcis.cs425.teamproject;

import java.io.*;
import java.util.Properties;

public class AppProperties {

    private static final String PROPERTIES_DIRECTORY = "conf";
    private static final String PROPERTIES_FILE = "app.properties";
    private static final String PROPERTIES_PREFIX = "app";
    
    private static final Properties PROPERTIES = new Properties();

    static {

        try {
            InputStream file = Thread.currentThread().getContextClassLoader().getResourceAsStream(PROPERTIES_DIRECTORY + File.separator + PROPERTIES_FILE);
            PROPERTIES.load(file);
        }
        catch (Exception e) {
            e.printStackTrace();
        }

    }

    public String getProperty(String key) {

        String fullKey = PROPERTIES_PREFIX + "." + key;
        String property = PROPERTIES.getProperty(fullKey);

        if (property == null || property.trim().length() == 0) {
            property = null;
        }
        
        return property;

    }

}
