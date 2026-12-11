#ifndef DELFT3D_DFLOWFM_MATLAB_API_H
#define DELFT3D_DFLOWFM_MATLAB_API_H

#ifdef __cplusplus
extern "C" {
#endif

extern int MAXSTRLEN;
extern int MAXDIMS;

void main(void);
void get_attribute(const char *name, char *value);
int initialize(const char *configuration_file);
void set_logger_c_callback(void *callback);
void get_version_string(char *version);
void deactivate_time_step_checking(void);
int dfm_init_user_timestep(const double *target_time);
int dfm_run_user_timestep(void);
int dfm_finalize_user_timestep(void);
int dfm_init_computational_timestep(const double *target_time, double *predicted_step);
int dfm_run_computational_timestep(double *actual_step);
int dfm_finalize_computational_timestep(void);
int update(double duration);
int finalize(void);
void get_start_time(double *time);
void get_end_time(double *time);
void get_time_step(double *time_step);
void get_current_time(double *time);
void dfm_compute_1d2d_coefficients(void);
void get_string_attribute(const char *name, char *value);
void get_var_count(int *count);
void get_var_name(int index, char *name);
void get_var_type(const char *name, char *type);
void get_var_location(const char *name, char *location);
void get_var_rank(const char *name, int *rank);
void get_var_shape(const char *name, int *shape);
void get_2d_int(const char *name, void **data);
void get_var(const char *name, void **data);
void set_var(const char *name, void *data);
void set_var_slice(const char *name, const int *start, const int *count, void *data);
void on_land_change(void);
void update_land(const int *node_index, const double *new_elevation);
int dfm_add_features(const char *feature_name, const double *x, const double *y,
                     const double *z, const int *points_per_feature,
                     const int *feature_count, const int *keep_existing);
void get_compound_field(const char *set_name, const char *item_name,
                        const char *field_name, void **data);
void set_compound_field(const char *set_name, const char *item_name,
                        const char *field_name, void *data);
void get_compound_field_name(const char *set_name, const int *field_index, char *field_name);
void get_compound_field_type(const char *set_name, const char *field_name, char *type);
void get_compound_field_rank(const char *set_name, const char *field_name, int *rank);
void get_compound_field_shape(const char *set_name, const char *field_name, int *shape);
void get_1d_double(const char *name, void **data);
void get_1d_int(const char *name, void **data);
void get_2d_double(const char *name, void **data);
void set_1d_double_at_index(const char *name, int index, double value);
void set_1d_double(const char *name, void *data);
void set_2d_double(const char *name, void *data);
void set_1d_int(const char *name, void *data);
void set_2d_int(const char *name, void *data);
void find_cells(const char *network_file, int *cell_count, int *max_nodes, void **connectivity);
void get_snapped_feature(const char *feature_type, const int *input_count,
                         void **x_input, void **y_input, int *output_count,
                         void **x_output, void **y_output, void **feature_ids,
                         int *error_code);
void write_netgeom(const char *network_file);
void write_partition_metis(const char *network_file, const char *output_file,
                           const int *partition_count, const int *contiguous);
void write_partition_pol(const char *network_file, const char *output_file,
                         const char *polygon_file);
int get_snapped_flow_links_indexes(const int *input_count, void **x_coordinates,
                                   void **y_coordinates, const int *start_index,
                                   int *output_count, void **indexes);
void dfm_generate_volume_tables(double increment);
void write_1D_flowgeom_ugrid(const int *netcdf_id);

#ifdef __cplusplus
}
#endif

#endif
