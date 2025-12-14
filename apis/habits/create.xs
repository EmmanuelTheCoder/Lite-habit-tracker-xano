// Create a new habit for the authenticated user
query "habits/create" verb=POST {
  api_group = "habits"
  auth = "user"

  input {
    // Habit name
    text name filters=trim
  
    // Optional habit description
    text? description filters=trim
  
    // Optional category
    text? category filters=trim
  
    enum? frequency? {
      values = ["daily", "weekly", "monthly"]
    }
  
    // Array of weekday indices (0..6) when habit is due
    int[]? target_days
  
    bool? is_public?
  }

  stack {
    db.add habits {
      data = {
        user_id    : $auth.id
        name       : $input.name
        description: $input.description
        category   : $input.category
        frequency  : $input.frequency
        target_days: $input.target_days
        is_public  : $input.is_public
        created_at : "now"
      }
    } as $habit
  }

  response = $habit
}