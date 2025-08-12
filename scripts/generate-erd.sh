#!/bin/bash

# ERD (Entity Relationship Diagram) Generator Script
# Generates database schema diagrams based on repository analysis

set -e

INPUT_PATH=${INPUT_INPUT_PATH:-"/workspace"}
OUTPUT_PATH=${INPUT_OUTPUT_DIR:-"/workspace/docs/diagrams/erd"}
INCLUDE_INDEXES=${INPUT_INCLUDE_INDEXES:-"true"}
INCLUDE_CONSTRAINTS=${INPUT_INCLUDE_CONSTRAINTS:-"true"}

echo "🏗️ Generating ERD diagrams..."
echo "Input path: $INPUT_PATH"
echo "Output path: $OUTPUT_PATH"
echo "Include indexes: $INCLUDE_INDEXES"
echo "Include constraints: $INCLUDE_CONSTRAINTS"

# Create output directory
mkdir -p "$OUTPUT_PATH"

# Function to analyze SQL schema files
analyze_sql_schemas() {
    local sql_files=()
    local table_info=()
    
    echo "🔍 Analyzing SQL schema files..."
    
    while IFS= read -r -d '' file; do
        sql_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.sql" -type f -print0)
    
    for file in "${sql_files[@]}"; do
        if [ -f "$file" ]; then
            # Extract CREATE TABLE statements
            local tables=$(grep -i "CREATE TABLE" "$file" | sed -E 's/.*CREATE TABLE\s+`?([^`\s(]+).*/\1/')
            
            while IFS= read -r table_name; do
                if [ -n "$table_name" ]; then
                    # Extract table definition
                    local table_def=$(sed -n "/CREATE TABLE.*$table_name/,/);/p" "$file")
                    
                    # Extract columns
                    local columns=$(echo "$table_def" | grep -E "^\s*\w+\s+" | grep -v "CREATE TABLE" | grep -v "PRIMARY KEY" | grep -v "FOREIGN KEY" | grep -v "INDEX")
                    
                    # Extract primary keys
                    local primary_keys=$(echo "$table_def" | grep -i "PRIMARY KEY" | sed -E 's/.*PRIMARY KEY\s*\(([^)]+)\).*/\1/' | tr ',' '\n' | xargs)
                    
                    # Extract foreign keys
                    local foreign_keys=$(echo "$table_def" | grep -i "FOREIGN KEY" | sed -E 's/.*FOREIGN KEY\s*\(([^)]+)\)\s*REFERENCES\s+([^(]+)\s*\(([^)]+)\).*/\1:\2.\3/')
                    
                    table_info+=("$table_name|$columns|$primary_keys|$foreign_keys")
                fi
            done <<< "$tables"
        fi
    done
    
    printf '%s\n' "${table_info[@]}"
}

# Function to analyze Django models
analyze_django_models() {
    local model_files=()
    local table_info=()
    
    echo "🔍 Analyzing Django models..."
    
    while IFS= read -r -d '' file; do
        model_files+=("$file")
    done < <(find "$INPUT_PATH" -name "models.py" -type f -print0)
    
    for file in "${model_files[@]}"; do
        if [ -f "$file" ]; then
            # Extract model classes
            local models=$(grep -E "^class\s+\w+.*Model" "$file" | sed -E 's/class\s+(\w+).*/\1/')
            
            while IFS= read -r model_name; do
                if [ -n "$model_name" ]; then
                    # Extract fields from model
                    local fields=$(sed -n "/^class $model_name/,/^class\|^$/p" "$file" | grep -E "^\s+\w+\s*=" | sed 's/^\s*//')
                    
                    # Convert Django field types to SQL equivalents
                    local sql_fields=""
                    while IFS= read -r field; do
                        if [ -n "$field" ]; then
                            local field_name=$(echo "$field" | cut -d'=' -f1 | xargs)
                            local field_type=$(echo "$field" | sed -E 's/.*=\s*models\.([^(]+).*/\1/')
                            
                            case "$field_type" in
                                "CharField") sql_fields="$sql_fields\n$field_name VARCHAR" ;;
                                "IntegerField") sql_fields="$sql_fields\n$field_name INTEGER" ;;
                                "DateTimeField") sql_fields="$sql_fields\n$field_name DATETIME" ;;
                                "BooleanField") sql_fields="$sql_fields\n$field_name BOOLEAN" ;;
                                "TextField") sql_fields="$sql_fields\n$field_name TEXT" ;;
                                "ForeignKey") 
                                    local ref_model=$(echo "$field" | sed -E "s/.*ForeignKey\s*\(\s*['\"]?([^',\"]+).*/\1/")
                                    sql_fields="$sql_fields\n${field_name}_id INTEGER REFERENCES $ref_model(id)"
                                    ;;
                                *) sql_fields="$sql_fields\n$field_name VARCHAR" ;;
                            esac
                        fi
                    done <<< "$fields"
                    
                    # Assume 'id' as primary key for Django models
                    local primary_keys="id"
                    
                    # Extract foreign key relationships
                    local foreign_keys=$(echo -e "$fields" | grep "ForeignKey" | sed -E 's/.*ForeignKey\s*\(\s*['\''"]?([^'\'',\"]+).*/\1/')
                    
                    table_info+=("$model_name|$sql_fields|$primary_keys|$foreign_keys")
                fi
            done <<< "$models"
        fi
    done
    
    printf '%s\n' "${table_info[@]}"
}

# Function to analyze Entity Framework models
analyze_ef_models() {
    local model_files=()
    local table_info=()
    
    echo "🔍 Analyzing Entity Framework models..."
    
    while IFS= read -r -d '' file; do
        model_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.cs" -exec grep -l "DbContext\|DbSet" {} \; -print0)
    
    for file in "${model_files[@]}"; do
        if [ -f "$file" ]; then
            # Extract DbSet properties (tables)
            local dbsets=$(grep -E "DbSet<\w+>" "$file" | sed -E 's/.*DbSet<(\w+)>.*/\1/')
            
            while IFS= read -r model_name; do
                if [ -n "$model_name" ]; then
                    # Look for corresponding model class file
                    local model_file=$(find "$INPUT_PATH" -name "${model_name}.cs" -type f | head -1)
                    
                    if [ -f "$model_file" ]; then
                        # Extract properties from model class
                        local properties=$(grep -E "^\s*public\s+\w+\s+\w+\s*\{" "$model_file" | sed 's/^\s*//')
                        
                        local sql_fields=""
                        local foreign_keys=""
                        
                        while IFS= read -r prop; do
                            if [ -n "$prop" ]; then
                                local prop_type=$(echo "$prop" | sed -E 's/public\s+(\w+)\s+.*/\1/')
                                local prop_name=$(echo "$prop" | sed -E 's/public\s+\w+\s+(\w+)\s*.*/\1/')
                                
                                case "$prop_type" in
                                    "string") sql_fields="$sql_fields\n$prop_name VARCHAR" ;;
                                    "int"|"int?") sql_fields="$sql_fields\n$prop_name INTEGER" ;;
                                    "DateTime"|"DateTime?") sql_fields="$sql_fields\n$prop_name DATETIME" ;;
                                    "bool"|"bool?") sql_fields="$sql_fields\n$prop_name BOOLEAN" ;;
                                    "decimal"|"decimal?") sql_fields="$sql_fields\n$prop_name DECIMAL" ;;
                                    *)
                                        # Check if it's a navigation property (foreign key)
                                        if echo "$prop_name" | grep -q "Id$"; then
                                            sql_fields="$sql_fields\n$prop_name INTEGER"
                                        elif [ "$prop_type" != "ICollection" ]; then
                                            foreign_keys="$foreign_keys $prop_type"
                                            sql_fields="$sql_fields\n${prop_name}Id INTEGER REFERENCES $prop_type(Id)"
                                        fi
                                        ;;
                                esac
                            fi
                        done <<< "$properties"
                        
                        # Look for [Key] attribute or assume Id as primary key
                        local primary_keys="Id"
                        if grep -q "\[Key\]" "$model_file"; then
                            primary_keys=$(grep -A1 "\[Key\]" "$model_file" | tail -1 | sed -E 's/.*public\s+\w+\s+(\w+).*/\1/')
                        fi
                        
                        table_info+=("$model_name|$sql_fields|$primary_keys|$foreign_keys")
                    fi
                fi
            done <<< "$dbsets"
        fi
    done
    
    printf '%s\n' "${table_info[@]}"
}

# Function to analyze JPA/Hibernate entities
analyze_jpa_entities() {
    local entity_files=()
    local table_info=()
    
    echo "🔍 Analyzing JPA/Hibernate entities..."
    
    while IFS= read -r -d '' file; do
        entity_files+=("$file")
    done < <(find "$INPUT_PATH" -name "*.java" -exec grep -l "@Entity" {} \; -print0)
    
    for file in "${entity_files[@]}"; do
        if [ -f "$file" ]; then
            local class_name=$(grep -E "^(public\s+)?class\s+\w+" "$file" | sed -E 's/.*class\s+(\w+).*/\1/')
            
            if [ -n "$class_name" ]; then
                # Extract table name from @Table annotation or use class name
                local table_name="$class_name"
                if grep -q "@Table" "$file"; then
                    local table_annotation=$(grep "@Table" "$file" | head -1)
                    if echo "$table_annotation" | grep -q "name"; then
                        table_name=$(echo "$table_annotation" | sed -E 's/.*name[[:space:]]*=[[:space:]]*["\047]([^"\047]+).*/\1/')
                    fi
                fi
                
                # Extract fields with JPA annotations
                local fields=$(grep -B1 -A1 "private\s\+\w\+\s\+\w\+" "$file" | grep -E "(private|@)")
                
                local sql_fields=""
                local primary_keys=""
                local foreign_keys=""
                
                while IFS= read -r field_info; do
                    if [ -n "$field_info" ]; then
                        local field_type=$(echo "$field_info" | sed -E 's/.*private\s+(\w+)\s+.*/\1/')
                        local field_name=$(echo "$field_info" | sed -E 's/.*private\s+\w+\s+(\w+).*/\1/')
                        
                        # Check for primary key
                        if echo "$field_info" | grep -q "@Id"; then
                            primary_keys="$field_name"
                        fi
                        
                        # Check for foreign key relationships
                        if echo "$field_info" | grep -q "@ManyToOne\|@OneToOne"; then
                            foreign_keys="$foreign_keys $field_type"
                            sql_fields="$sql_fields\n${field_name}_id INTEGER REFERENCES $field_type(id)"
                        elif echo "$field_info" | grep -q "@OneToMany\|@ManyToMany"; then
                            # Skip collection fields in table definition
                            continue
                        else
                            # Map Java types to SQL types
                            case "$field_type" in
                                "String") sql_fields="$sql_fields\n$field_name VARCHAR" ;;
                                "Integer"|"int"|"Long"|"long") sql_fields="$sql_fields\n$field_name INTEGER" ;;
                                "Date"|"LocalDateTime"|"Timestamp") sql_fields="$sql_fields\n$field_name DATETIME" ;;
                                "Boolean"|"boolean") sql_fields="$sql_fields\n$field_name BOOLEAN" ;;
                                "BigDecimal"|"Double"|"double") sql_fields="$sql_fields\n$field_name DECIMAL" ;;
                                *) sql_fields="$sql_fields\n$field_name VARCHAR" ;;
                            esac
                        fi
                    fi
                done <<< "$fields"
                
                table_info+=("$table_name|$sql_fields|$primary_keys|$foreign_keys")
            fi
        fi
    done
    
    printf '%s\n' "${table_info[@]}"
}

# Function to generate ERD diagram
generate_erd_diagram() {
    local table_data="$1"
    local schema_name="$2"
    
    cat > "$OUTPUT_PATH/database-schema-${schema_name}.puml" << EOF
@startuml Database_Schema_${schema_name^}
!theme plain

skinparam class {
    BackgroundColor #FEFECE
    BorderColor #A80036
    ArrowColor #A80036
}

title Database Schema - ${schema_name^}

EOF

    # Generate entities
    echo "$table_data" | while IFS='|' read -r table_name columns primary_keys foreign_keys; do
        if [ -n "$table_name" ]; then
            echo "entity \"$table_name\" {" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
            
            # Add primary key fields first
            if [ -n "$primary_keys" ]; then
                echo "$primary_keys" | tr ' ' '\n' | while read -r pk; do
                    if [ -n "$pk" ]; then
                        echo "  * $pk : PRIMARY KEY" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
                    fi
                done
                echo "  --" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
            fi
            
            # Add other columns
            if [ -n "$columns" ]; then
                echo -e "$columns" | while IFS= read -r column; do
                    if [ -n "$column" ] && ! echo "$primary_keys" | grep -q "$(echo "$column" | cut -d' ' -f1)"; then
                        # Format column information
                        local col_name=$(echo "$column" | cut -d' ' -f1)
                        local col_type=$(echo "$column" | cut -d' ' -f2-)
                        
                        if echo "$column" | grep -q "REFERENCES"; then
                            echo "  $col_name : FOREIGN KEY $col_type" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
                        else
                            echo "  $col_name : $col_type" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
                        fi
                    fi
                done
            fi
            
            echo "}" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
            echo "" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
        fi
    done
    
    # Generate relationships
    echo "$table_data" | while IFS='|' read -r table_name columns primary_keys foreign_keys; do
        if [ -n "$table_name" ] && [ -n "$foreign_keys" ]; then
            echo "$foreign_keys" | tr ' ' '\n' | while read -r fk; do
                if [ -n "$fk" ] && [ "$fk" != "" ]; then
                    # Extract relationship information
                    if echo "$fk" | grep -q ":"; then
                        local ref_table=$(echo "$fk" | cut -d':' -f2 | cut -d'.' -f1)
                        echo "$ref_table ||--o{ $table_name" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
                    else
                        echo "$fk ||--o{ $table_name" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
                    fi
                fi
            done
        fi
    done
    
    echo "" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
    echo "@enduml" >> "$OUTPUT_PATH/database-schema-${schema_name}.puml"
}

# Main execution
echo "🔍 Searching for database schemas..."

# Analyze SQL files
sql_tables=$(analyze_sql_schemas)
if [ -n "$sql_tables" ]; then
    echo "📊 Generating ERD from SQL schemas..."
    generate_erd_diagram "$sql_tables" "sql"
fi

# Analyze Django models
django_tables=$(analyze_django_models)
if [ -n "$django_tables" ]; then
    echo "📊 Generating ERD from Django models..."
    generate_erd_diagram "$django_tables" "django"
fi

# Analyze Entity Framework models
ef_tables=$(analyze_ef_models)
if [ -n "$ef_tables" ]; then
    echo "📊 Generating ERD from Entity Framework models..."
    generate_erd_diagram "$ef_tables" "entityframework"
fi

# Analyze JPA entities
jpa_tables=$(analyze_jpa_entities)
if [ -n "$jpa_tables" ]; then
    echo "📊 Generating ERD from JPA entities..."
    generate_erd_diagram "$jpa_tables" "jpa"
fi

# Generate overview ERD combining all schemas
echo "📊 Generating overview ERD..."
cat > "$OUTPUT_PATH/database-overview.puml" << EOF
@startuml Database_Overview
!theme plain

title Database Overview - All Schemas

note top : This diagram shows the main entities across all detected schemas

EOF

# Combine all table data for overview
all_tables=""
[ -n "$sql_tables" ] && all_tables="$all_tables\n$sql_tables"
[ -n "$django_tables" ] && all_tables="$all_tables\n$django_tables"
[ -n "$ef_tables" ] && all_tables="$all_tables\n$ef_tables"
[ -n "$jpa_tables" ] && all_tables="$all_tables\n$jpa_tables"

if [ -n "$all_tables" ]; then
    echo -e "$all_tables" | head -10 | while IFS='|' read -r table_name columns primary_keys foreign_keys; do
        if [ -n "$table_name" ]; then
            echo "entity \"$table_name\" {" >> "$OUTPUT_PATH/database-overview.puml"
            echo "  * id : PRIMARY KEY" >> "$OUTPUT_PATH/database-overview.puml"
            echo "  ..." >> "$OUTPUT_PATH/database-overview.puml"
            echo "}" >> "$OUTPUT_PATH/database-overview.puml"
        fi
    done
fi

echo "@enduml" >> "$OUTPUT_PATH/database-overview.puml"

# Create index file
cat > "$OUTPUT_PATH/index.md" << 'EOF'
# Entity Relationship Diagrams

Generated on: $(date -u)

## Available Schemas

EOF

for puml_file in "$OUTPUT_PATH"/*.puml; do
    if [ -f "$puml_file" ]; then
        filename=$(basename "$puml_file" .puml)
        title=$(echo "$filename" | sed 's/-/ /g' | sed 's/\b\w/\U&/g')
        schema_type=$(echo "$filename" | sed 's/database-schema-//' | sed 's/database-//')
        echo "- **[$title]($filename.puml)** - $schema_type schema entities and relationships" >> "$OUTPUT_PATH/index.md"
    fi
done

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Configuration" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"
echo "- **Include Indexes**: $INCLUDE_INDEXES" >> "$OUTPUT_PATH/index.md"
echo "- **Include Constraints**: $INCLUDE_CONSTRAINTS" >> "$OUTPUT_PATH/index.md"
echo "- **Schemas Detected**: $(ls -1 "$OUTPUT_PATH"/database-schema-*.puml 2>/dev/null | wc -l)" >> "$OUTPUT_PATH/index.md"
echo "- **Total Files**: $(ls -1 "$OUTPUT_PATH"/*.puml 2>/dev/null | wc -l)" >> "$OUTPUT_PATH/index.md"

echo "" >> "$OUTPUT_PATH/index.md"
echo "## Schema Types Analyzed" >> "$OUTPUT_PATH/index.md"
echo "" >> "$OUTPUT_PATH/index.md"

if [ -n "$sql_tables" ]; then
    echo "- **SQL**: Direct SQL schema files" >> "$OUTPUT_PATH/index.md"
fi
if [ -n "$django_tables" ]; then
    echo "- **Django**: Python Django ORM models" >> "$OUTPUT_PATH/index.md"
fi
if [ -n "$ef_tables" ]; then
    echo "- **Entity Framework**: .NET Core ORM models" >> "$OUTPUT_PATH/index.md"
fi
if [ -n "$jpa_tables" ]; then
    echo "- **JPA/Hibernate**: Java persistence entities" >> "$OUTPUT_PATH/index.md"
fi

echo "✅ ERD diagrams generated successfully!"
echo "📁 Output directory: $OUTPUT_PATH"
echo "📄 Files created:"
ls -la "$OUTPUT_PATH/"
