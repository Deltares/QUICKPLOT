classdef DFlowFM < handle
    %DFlowFM MATLAB wrapper for the D-Flow FM shared library.
    % The DLL has process-global model state; use one DFlowFM object at a time.
    %
    % `DFlowFM.m` loads the D-Flow FM shared library with MATLAB's
    % `loadlibrary`/`calllib` interface. The accompanying `dflowfm_api.h`
    % declares the C ABI for the exported BMI, DFM-specific, and
    % volume-tool functions in the DLL. Use a MATLAB installation with
    % shared-library support and a D-Flow FM binary built for the same
    % operating system and architecture.
    %
    %   model = DFlowFM('C:\path\to\dflowfm.dll');
    %   model.initialize('C:\path\to\model.mdu');
    %
    %   while model.getCurrentTime() < model.getEndTime()
    %     remainingTime = model.getEndTime() - model.getCurrentTime();
    %     model.update(min(model.getTimeStep(), remainingTime));
    %   end
    %
    % model.finalize();
    % delete(model);
    %
    % Calling the full exported API
    %
    % `callApi` forwards any function declared in `dflowfm_api.h` to
    % MATLAB's `calllib`. This includes the variable metadata and data
    % functions (`get_var_count`, `get_var_name`, `get_var_type`,
    % `get_var_rank`, `get_var_shape`, `get_var`, `set_var`, and
    % `set_var_slice`), compound fields, the split computational/user
    % timestep functions, mesh and feature helpers, and volume table
    % functions.
    %
    % For example, query the variable count using a pointer argument:
    %
    % count = libpointer('int32Ptr', 0);
    % model.callApi('get_var_count', count);
    % numberOfVariables = count.Value;
    %
    % For pointer-based array operations, allocate a MATLAB `libpointer` of
    % the matching C type and pass it to `callApi`. The corresponding
    % `get_var*` functions that return a C pointer take a `void **` output
    % parameter; the `set_var*` functions take a `void *` to caller-owned
    % data. Use the metadata functions to determine variable type, rank,
    % shape, and names before allocating arrays. Scalar input arguments are
    % passed by reference unless the C declaration specifies otherwise;
    % `get_var_name`'s index, `set_1d_double_at_index`'s index and value,
    % `update`'s duration, and `dfm_generate_volume_tables`' increment are
    % passed by value. Character arguments are C strings.
    %
    % The DLL and its dependent libraries must be discoverable by the
    % operating system's library loader. `initialize` changes MATLAB's
    % current directory to the configuration file's folder so relative
    % model paths resolve as in a normal D-Flow FM run; `finalize` restores
    % the previous directory. The class finalizes and unloads the library
    % when deleted. `callApi` is the low-level interface and does not
    % change the class's lifecycle tracking; use it only when the model is
    % in the appropriate state.
    %
    % The D-Flow FM DLL maintains process-global model state, so use only
    % one `DFlowFM` object at a time. Function prototypes describe the
    % exported ABI; consult the D-Flow FM BMI source/API documentation for
    % each function's semantics and any API-specific array ownership or
    % index-base rules.


    properties (SetAccess = private)
        IsInitialized = false
    end

    properties (Access = private)
        LibraryAlias = 'dflowfm_matlab'
        IsLoaded = false
        OriginalDirectory = ''
    end

    methods
        function obj = DFlowFM(libraryPath)
            %DFlowFM Load dflowfm.dll (or the platform-specific shared library).
            if ~(ischar(libraryPath) || (isstring(libraryPath) && isscalar(libraryPath)))
                error('DFlowFM:InvalidLibraryPath', ...
                    'libraryPath must be a character vector or a string scalar.');
            end
            libraryPath = char(libraryPath);
            if ~isfile(libraryPath)
                error('DFlowFM:LibraryNotFound', 'D-Flow FM library not found: %s', libraryPath);
            end
            if libisloaded(obj.LibraryAlias)
                error('DFlowFM:LibraryAlreadyLoaded', ...
                    'The library alias %s is already loaded in MATLAB.', obj.LibraryAlias);
            end

            headerPath = fullfile(fileparts(mfilename('fullpath')), 'dflowfm_api.h');
            if ~isfile(headerPath)
                error('DFlowFM:HeaderNotFound', 'D-Flow FM API header not found: %s', headerPath);
            end
            loadlibrary(libraryPath, headerPath, 'alias', obj.LibraryAlias);
            obj.IsLoaded = true;
        end

        function initialize(obj, configurationFile)
            %INITIALIZE Initialize the model from an MDU configuration file.
            obj.requireLoaded();
            if obj.IsInitialized
                error('DFlowFM:AlreadyInitialized', 'This D-Flow FM model is already initialized.');
            end
            if ~(ischar(configurationFile) || ...
                    (isstring(configurationFile) && isscalar(configurationFile)))
                error('DFlowFM:InvalidConfigurationPath', ...
                    'configurationFile must be a character vector or a string scalar.');
            end
            configurationFile = char(configurationFile);
            [configurationDirectory, name, extension] = fileparts(configurationFile);
            if isempty(configurationDirectory)
                configurationDirectory = pwd;
            elseif ~isfolder(configurationDirectory)
                configurationDirectory = fullfile(pwd, configurationDirectory);
            end
            configurationFile = fullfile(configurationDirectory, [name extension]);
            if ~isfile(configurationFile)
                error('DFlowFM:ConfigurationNotFound', ...
                    'Configuration file not found: %s', configurationFile);
            end

            previousDirectory = pwd;
            cd(configurationDirectory);
            obj.OriginalDirectory = previousDirectory;
            try
                status = calllib(obj.LibraryAlias, 'initialize', [name extension]);
            catch exception
                obj.restoreWorkingDirectory();
                rethrow(exception);
            end
            if status ~= 0
                obj.restoreWorkingDirectory();
                error('DFlowFM:InitializeFailed', ...
                    'D-Flow FM initialize returned status %d.', status);
            end
            obj.IsInitialized = true;
        end

        function status = update(obj, duration)
            %UPDATE Advance the model by duration in the model's time units.
            obj.requireInitialized();
            if ~isnumeric(duration) || ~isscalar(duration) || ...
                    ~isreal(duration) || ~isfinite(duration) || duration <= 0
                error('DFlowFM:InvalidDuration', ...
                    'duration must be a finite, positive real scalar.');
            end
            status = calllib(obj.LibraryAlias, 'update', double(duration));
            if status ~= 0
                error('DFlowFM:UpdateFailed', 'D-Flow FM update returned status %d.', status);
            end
        end

        function value = getCurrentTime(obj)
            %GETCURRENTTIME Return the model's current time.
            obj.requireInitialized();
            value = obj.readTime('get_current_time');
        end

        function value = getStartTime(obj)
            %GETSTARTTIME Return the model's configured start time.
            obj.requireInitialized();
            value = obj.readTime('get_start_time');
        end

        function value = getEndTime(obj)
            %GETENDTIME Return the model's configured end time.
            obj.requireInitialized();
            value = obj.readTime('get_end_time');
        end

        function value = getTimeStep(obj)
            %GETTIMESTEP Return the configured user timestep.
            obj.requireInitialized();
            value = obj.readTime('get_time_step');
        end

        function varargout = callApi(obj, functionName, varargin)
            %CALLAPI Call any function declared in dflowfm_api.h.
            % Pointer arguments must be supplied as MATLAB libpointer objects.
            obj.requireLoaded();
            if ~(ischar(functionName) || ...
                    (isstring(functionName) && isscalar(functionName)))
                error('DFlowFM:InvalidFunctionName', ...
                    'functionName must be a character vector or a string scalar.');
            end
            functionName = char(functionName);
            if ~any(strcmp(functionName, libfunctions(obj.LibraryAlias)))
                error('DFlowFM:UnknownFunction', ...
                    'Function %s is not declared by the loaded D-Flow FM API.', functionName);
            end
            if nargout == 0
                calllib(obj.LibraryAlias, functionName, varargin{:});
            else
                [varargout{1:nargout}] = calllib(obj.LibraryAlias, functionName, varargin{:});
            end
        end

        function status = finalize(obj)
            %FINALIZE Write final output, finalize the model, and restore the original folder.
            obj.requireInitialized();
            try
                status = calllib(obj.LibraryAlias, 'finalize');
            catch exception
                obj.restoreWorkingDirectory();
                obj.IsInitialized = false;
                rethrow(exception);
            end
            obj.IsInitialized = false;
            obj.restoreWorkingDirectory();
            if status ~= 0
                error('DFlowFM:FinalizeFailed', ...
                    'D-Flow FM finalize returned status %d.', status);
            end
        end

        function delete(obj)
            %DELETE Finalize the model and unload the library owned by this object.
            if obj.IsInitialized
                obj.finalize();
            end
            if obj.IsLoaded && libisloaded(obj.LibraryAlias)
                unloadlibrary(obj.LibraryAlias);
                obj.IsLoaded = false;
            end
            obj.restoreWorkingDirectory();
        end
    end

    methods (Access = private)
        function value = readTime(obj, functionName)
            pointer = libpointer('doublePtr', 0);
            calllib(obj.LibraryAlias, functionName, pointer);
            value = pointer.Value;
        end

        function requireLoaded(obj)
            if ~obj.IsLoaded || ~libisloaded(obj.LibraryAlias)
                error('DFlowFM:LibraryNotLoaded', 'The D-Flow FM library is not loaded.');
            end
        end

        function requireInitialized(obj)
            obj.requireLoaded();
            if ~obj.IsInitialized
                error('DFlowFM:NotInitialized', 'Initialize the model before calling this method.');
            end
        end

        function restoreWorkingDirectory(obj)
            if ~isempty(obj.OriginalDirectory)
                originalDirectory = obj.OriginalDirectory;
                obj.OriginalDirectory = '';
                if isfolder(originalDirectory)
                    cd(originalDirectory);
                end
            end
        end
    end
end
