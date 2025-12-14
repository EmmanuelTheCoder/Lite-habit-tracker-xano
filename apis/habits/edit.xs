// Edit a user's habit (must be owner)
query "habits/edit" verb=POST {
  api_group = "habits"
  auth = "user"

  input {
    // Habit id to edit
    int habit_id
  
    text? name filters=trim
    text? description filters=trim
    text? category filters=trim
    enum? frequency {
      values = ["daily", "weekly", "monthly"]
    }
  
    int[]? target_days
    bool? is_active
    bool? is_public
  }

  stack {
    db.get habits {
      field_name = "id"
      field_value = $input.habit_id
    } as $habit
  
    precondition ($habit != null && $habit.user_id == $auth.id) {
      error_type = "accessdenied"
      error = "Not authorized to edit this habit"
    }
  
    db.edit habits {
      field_name = "id"
      field_value = $input.habit_id
      data = {
        name       : $input.name? $input.name : $habit.name
        description: $input.description? $input.description : $habit.description
        category   : $input.category? $input.category : $habit.category
        frequency  : $input.frequency? $input.frequency : $habit.frequency
        target_days: $input.target_days? $input.target_days : $habit.target_days
        is_active  : $input.is_active? $input.is_active : $habit.is_active
        is_public  : $input.is_public? $input.is_public : $habit.is_public
      }
    } as $updated
  }

  response = $updated
}