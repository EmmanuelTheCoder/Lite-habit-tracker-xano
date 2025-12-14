// User milestones and awards
table achievements {
  auth = false

  schema {
    // Primary key
    int id
  
    // User who earned the achievement
    int user_id {
      table = ""
    }
  
    // Achievement name
    text name filters=trim
  
    // Optional description
    text? description filters=trim
  
    timestamp awarded_at?=now
  
    // Optional metadata (e.g., habit id, streak length)
    json? metadata
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree", field: [{name: "user_id", op: "asc"}]}
    {
      type : "btree|unique"
      field: [{name: "user_id"}, {name: "name", op: "asc"}]
    }
  ]
}