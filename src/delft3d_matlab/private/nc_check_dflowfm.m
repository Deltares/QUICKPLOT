function is_dflowfm = nc_check_dflowfm(nc)
% NC_CHECK_DFLOWFM Checks if a netCDF file is written by D-Flow FM.

%----- LGPL --------------------------------------------------------------------
%                                                                               
%   Copyright (C) 2011-2026 Stichting Deltares.                                     
%                                                                               
%   This library is free software; you can redistribute it and/or                
%   modify it under the terms of the GNU Lesser General Public                   
%   License as published by the Free Software Foundation version 2.1.                         
%                                                                               
%   This library is distributed in the hope that it will be useful,              
%   but WITHOUT ANY WARRANTY; without even the implied warranty of               
%   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU            
%   Lesser General Public License for more details.                              
%                                                                               
%   You should have received a copy of the GNU Lesser General Public             
%   License along with this library; if not, see <http://www.gnu.org/licenses/>. 
%                                                                               
%   contact: delft3d.support@deltares.nl                                         
%   Stichting Deltares                                                           
%   P.O. Box 177                                                                 
%   2600 MH Delft, The Netherlands                                               
%                                                                               
%   All indications and logos of, and references to, "Delft3D" and "Deltares"    
%   are registered trademarks of Stichting Deltares, and remain the property of  
%   Stichting Deltares. All rights reserved.                                     
%                                                                               
%-------------------------------------------------------------------------------
%   http://www.deltaressystems.com
%   $HeadURL$
%   $Id$

if isfield(nc.Attribute,'Name')
    gAtts = {nc.Attribute.Name};
else
    gAtts = {};
end
iSource = ustrcmpi('source',gAtts);
if iSource > 0
    is_dflowfm = ~isempty(strfind(nc.Attribute(iSource).Value,'D-Flow FM'));
else
    is_dflowfm = false;
end
if ~is_dflowfm
    iHistory = ustrcmpi('history',gAtts);
    if iHistory > 0
        is_dflowfm = ~isempty(strfind(nc.Attribute(iHistory).Value,'D-Flow FM'));
    end
end
